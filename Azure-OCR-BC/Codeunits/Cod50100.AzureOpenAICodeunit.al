codeunit 50100 "Azure OpenAI Helper"
{
    Subtype = Normal;
    procedure UploadAndProcessFile()
    var
        InStream: InStream;
        FileName: Text;
    begin
        UploadIntoStream('Upload Image', '', 'Image Files (*.png;*.jpg)|*.png;*.jpg', FileName, InStream);
        if FileName = '' then
            exit;
        ParseAndCreateSalesOrders(ExtractTextFromImageOCR(InStream, FileName));
    end;
    
    local procedure ExtractTextFromImageOCR(InStream: InStream; FileName: Text): Text
    var
        HttpClient: HttpClient;
        Request: HttpRequestMessage;
        Response: HttpResponseMessage;
        Headers: HttpHeaders;
        Content: HttpContent;
        Body: Text;
        ResponseText: Text;
        Base64Convert: Codeunit "Base64 Convert";
        Base64Image: Text;
        MimeType: Text;
        Json: JsonObject;
        Messages: JsonArray;
        UserMsg: JsonObject;
        ContentArray: JsonArray;
        TextPart: JsonObject;
        ImagePart: JsonObject;
        ImageUrl: JsonObject;
        Root: JsonObject;
        ChoiceToken: JsonToken;
        Choices: JsonArray;
        ChoiceObj: JsonToken;
        MessageToken: JsonToken;
        ContentToken: JsonToken;
    begin
        Base64Image := Base64Convert.ToBase64(InStream, false);

        if StrPos(LowerCase(FileName), '.png') > 0 then
            MimeType := 'image/png'
        else
            MimeType := 'image/jpeg';

        TextPart.Add('type', 'text');
        TextPart.Add('text',
            'You are an AI that extracts purchase orders into structured JSON.' +
            'Return ONLY valid JSON array. No explanation.' +
            'IMPORTANT RULES:' +
            '- Always extract ItemNo if present.' +
            '- Use exact item names if possible.' +
            '- Do not guess incorrect items.' +
            'Available Items:' +
            'ATHENS Desk (1896-S), Remote pump (F-100), Paper Coffee Cups (F-101).' +
            'Format:' +
            '[{' +
            '"CustomerName":"","ExternalDocNo":"","Items":[{"ItemNo":"","Description":"","Quantity":0,"UnitPrice":0}]' +
            '}]');

        ImageUrl.Add('url', 'data:' + MimeType + ';base64,' + Base64Image);
        ImagePart.Add('type', 'image_url');
        ImagePart.Add('image_url', ImageUrl);

        ContentArray.Add(TextPart);
        ContentArray.Add(ImagePart);

        UserMsg.Add('role', 'user');
        UserMsg.Add('content', ContentArray);

        Messages.Add(UserMsg);
        Json.Add('messages', Messages);
        Json.Add('max_tokens', 800);
        Json.WriteTo(Body);

        Content.WriteFrom(Body);
        Content.GetHeaders(Headers);
        Headers.Clear();
        Headers.Add('Content-Type', 'application/json');

        Request.SetRequestUri('https://adars-mmvm2hep-eastus2.cognitiveservices.azure.com/openai/deployments/gpt-4o/chat/completions?api-version=2025-01-01-preview');
        Request.Method := 'POST';
        Request.GetHeaders(Headers);
        Headers.Add('api-key', '');
        Request.Content := Content;

        if not HttpClient.Send(Request, Response) then
            Error('Vision API HTTP failed');

        Response.Content.ReadAs(ResponseText);

        Root.ReadFrom(ResponseText);
        Root.Get('choices', ChoiceToken);
        Choices := ChoiceToken.AsArray();
        Choices.Get(0, ChoiceObj);
        ChoiceObj.AsObject().Get('message', MessageToken);
        MessageToken.AsObject().Get('content', ContentToken);

        exit(ContentToken.AsValue().AsText());
    end;

    procedure ParseAndCreateSalesOrders(ContentText: Text)
    var
        Orders: JsonArray;
        OrderToken: JsonToken;
        OrderObj: JsonObject;
        Customer: Record Customer;
        CustomerName: Text;
        ExternalDocNo: Code[35];
        i: Integer;
    begin
        Message(ContentText);

        if not Orders.ReadFrom(ContentText) then
            Error('Invalid AI JSON array');

        for i := 0 to Orders.Count() - 1 do begin
            Orders.Get(i, OrderToken);
            OrderObj := OrderToken.AsObject();
            CustomerName := GetText(OrderObj, 'CustomerName');
            ExternalDocNo := GetText(OrderObj, 'ExternalDocNo');

            if not FindCustomer(CustomerName, Customer) then begin
                Message('Customer not found: %1', CustomerName);
                continue;
            end;

            CreateSalesOrder(OrderObj, Customer."No.", ExternalDocNo);
        end;
    end;

    procedure CreateSalesOrder(OrderObj: JsonObject; CustomerNo: Code[20]; ExternalDocNo: Code[35])
    var
        SalesHeader: Record "Sales Header";
        SalesLine: Record "Sales Line";
        ItemsToken: JsonToken;
        Items: JsonArray;
        ItemToken: JsonToken;
        ItemObj: JsonObject;
        ItemNo: Code[20];
        Description: Text;
        Quantity: Decimal;
        Price: Decimal;
        LineNo: Integer;
        i: Integer;
    begin
        SalesHeader.Init();
        SalesHeader."Document Type" := SalesHeader."Document Type"::Order;
        SalesHeader.Insert(true);
        SalesHeader.Validate("Sell-to Customer No.", CustomerNo);
        SalesHeader.Validate("External Document No.", ExternalDocNo);
        SalesHeader.Modify(true);

        LineNo := 10000;

        if OrderObj.Get('Items', ItemsToken) then begin
            Items := ItemsToken.AsArray();
            for i := 0 to Items.Count() - 1 do begin
                Items.Get(i, ItemToken);
                ItemObj := ItemToken.AsObject();

                ItemNo := GetText(ItemObj, 'ItemNo');
                Description := GetText(ItemObj, 'Description');
                Quantity := GetDecimal(ItemObj, 'Quantity');
                Price := GetDecimal(ItemObj, 'UnitPrice');

                if not ResolveItem(ItemNo, Description) then begin
                    Message('Item not found: %1', Description);
                    continue;
                end;

                SalesLine.Init();
                SalesLine."Document Type" := SalesHeader."Document Type";
                SalesLine."Document No." := SalesHeader."No.";
                SalesLine."Line No." := LineNo;
                SalesLine.Type := SalesLine.Type::Item;
                SalesLine.Validate("No.", ItemNo);
                SalesLine.Validate(Quantity, Quantity);
                SalesLine.Validate("Unit Price", Price);
                SalesLine.Insert(true);

                LineNo += 10000;
            end;
        end;

        Message('✅ Created SO: %1', SalesHeader."No.");
    end;


    procedure GetText(JObj: JsonObject; Keyword: Text): Text
    var
        Token: JsonToken;
    begin
        if JObj.Get(Keyword, Token) then
            exit(Token.AsValue().AsText());
        exit('');
    end;

    procedure GetDecimal(JObj: JsonObject; Keyword: Text): Decimal
    var
        Token: JsonToken;
    begin
        if JObj.Get(Keyword, Token) then
            exit(Token.AsValue().AsDecimal());
        exit(0);
    end;

    procedure FindCustomer(Name: Text; var Cust: Record Customer): Boolean
    begin
        Cust.Reset();
        Cust.SetRange(Name, Name);
        if Cust.FindFirst() then exit(true);

        Cust.Reset();
        Cust.SetFilter(Name, '@*%1*', Name);
        if Cust.FindFirst() then exit(true);

        Cust.Reset();
        Cust.SetFilter(Name, '@%1*', CopyStr(Name, 1, 6));
        if Cust.FindFirst() then exit(true);

        exit(false);
    end;

    procedure ResolveItem(var ItemNo: Code[20]; Description: Text): Boolean
    var
        Item: Record Item;
        ShortDesc: Text;
    begin
        if ItemNo <> '' then
            exit(Item.Get(ItemNo));

        Description := UpperCase(DelChr(Description, '=', ' '));

        Item.Reset();
        Item.SetRange(Description, Description);
        if Item.FindFirst() then begin ItemNo := Item."No."; exit(true); end;

        Item.Reset();
        Item.SetFilter(Description, '@*%1*', Description);
        if Item.FindFirst() then begin ItemNo := Item."No."; exit(true); end;

        ShortDesc := CopyStr(Description, 1, 6);
        Item.Reset();
        Item.SetFilter(Description, '@%1*', ShortDesc);
        if Item.FindFirst() then begin ItemNo := Item."No."; exit(true); end;

        exit(false);
    end;
}