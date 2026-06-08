codeunit 50101 "AI Invoice OCR"
{
    Subtype = Normal;

    // =========================================
    // 🔹 UPLOAD IMAGE → PURCHASE INVOICE
    // =========================================
    procedure UploadAndProcessInvoice()
    var
        InStream: InStream;
        FileName: Text;
    begin
        UploadIntoStream('Upload Invoice Image', '', 'Image Files (*.png;*.jpg)|*.png;*.jpg', FileName, InStream);
        if FileName = '' then
            exit;
        ParseAndCreatePurchaseInvoices(ExtractTextFromImageOCR(InStream, FileName));
    end;

    // =========================================
    // 🔹 GPT-4o VISION (OCR) - IDENTICAL TO SO
    // =========================================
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
     'You are an AI that extracts vendor invoices into structured JSON.' +
     'Return ONLY valid JSON array. No explanation. No markdown.' +
     'IMPORTANT: Use EXACT vendor names from this list:' +
     'Fabrikam Inc, another vendor name here, another vendor name here.' +
     'Format:' +
     '[{' +
     '"VendorName":"","VendorInvoiceNo":"","Lines":[{"Description":"","Amount":0}]' +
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

    // =========================================
    // 🔹 PARSE → PURCHASE INVOICES
    // =========================================
    procedure ParseAndCreatePurchaseInvoices(ContentText: Text)
    var
        Invoices: JsonArray;
        InvoiceToken: JsonToken;
        InvoiceObj: JsonObject;
        Vendor: Record Vendor;
        VendorName: Text;
        VendorInvoiceNo: Code[35];
        i: Integer;
    begin
        Message(ContentText);  // Debug - remove later

        if not Invoices.ReadFrom(ContentText) then
            Error('Invalid AI JSON: %1', ContentText);

        for i := 0 to Invoices.Count() - 1 do begin
            Invoices.Get(i, InvoiceToken);
            InvoiceObj := InvoiceToken.AsObject();

            VendorName := GetText(InvoiceObj, 'VendorName');
            VendorInvoiceNo := GetText(InvoiceObj, 'VendorInvoiceNo');

            if not FindVendor(VendorName, Vendor) then begin
                Message('Vendor not found: %1', VendorName);
                continue;
            end;

            CreatePurchaseInvoice(InvoiceObj, Vendor."No.", VendorInvoiceNo);
        end;
    end;

    // =========================================
    // 🔹 CREATE PURCHASE INVOICE
    // =========================================
    procedure CreatePurchaseInvoice(InvoiceObj: JsonObject; VendorNo: Code[20]; VendorInvoiceNo: Code[35])
    var
        PurchHeader: Record "Purchase Header";
        PurchLine: Record "Purchase Line";
        LinesToken: JsonToken;
        Lines: JsonArray;
        LineToken: JsonToken;
        LineObj: JsonObject;
        Description: Text;
        Amount: Decimal;
        GLAccount: Record "G/L Account";
        LineNo: Integer;
        i: Integer;
    begin
        PurchHeader.Init();
        PurchHeader."Document Type" := PurchHeader."Document Type"::Invoice;
        PurchHeader.Insert(true);

        PurchHeader.Validate("Buy-from Vendor No.", VendorNo);
        PurchHeader."Vendor Invoice No." := VendorInvoiceNo;
        PurchHeader.Modify(true);

        LineNo := 10000;

        if InvoiceObj.Get('Lines', LinesToken) then begin
            Lines := LinesToken.AsArray();

            for i := 0 to Lines.Count() - 1 do begin
                Lines.Get(i, LineToken);
                LineObj := LineToken.AsObject();

                Description := GetText(LineObj, 'Description');
                Amount := GetDecimal(LineObj, 'Amount');

                // Find first G/L Account (expense account)
                // You can improve this later with AI account mapping
                GLAccount.Reset();
                GLAccount.SetRange("Account Type", GLAccount."Account Type"::Posting);
                GLAccount.SetRange("Direct Posting", true);
                if not GLAccount.FindFirst() then begin
                    Message('No postable G/L Account found');
                    continue;
                end;

                PurchLine.Init();
                PurchLine."Document Type" := PurchHeader."Document Type";
                PurchLine."Document No." := PurchHeader."No.";
                PurchLine."Line No." := LineNo;
                PurchLine.Type := PurchLine.Type::"G/L Account";
                PurchLine.Validate("No.", GLAccount."No.");
                PurchLine.Validate(Description, Description);
                PurchLine.Validate("Direct Unit Cost", Amount);
                PurchLine.Validate(Quantity, 1);
                PurchLine.Insert(true);

                LineNo += 10000;
            end;
        end;

        Message('✅ Created Purchase Invoice: %1', PurchHeader."No.");
    end;

    // =========================================
    // 🔹 HELPERS - SAME AS YOUR SO CODE
    // =========================================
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

   procedure FindVendor(Name: Text; var Vend: Record Vendor): Boolean
var
    FirstWord: Text;
begin
    Vend.Reset();
    Vend.SetRange(Name, Name);
    if Vend.FindFirst() then exit(true);

    Vend.Reset();
    Vend.SetFilter(Name, '@*%1*', Name);
    if Vend.FindFirst() then exit(true);

    FirstWord := CopyStr(Name, 1, StrPos(Name, ' ') - 1);
    Message('FirstWord extracted: "%1"', FirstWord);  // ← Debug

    if FirstWord <> '' then begin
        Vend.Reset();
        Vend.SetFilter(Name, '@%1*', FirstWord);
        if Vend.FindFirst() then exit(true);
    end;

    exit(false);
end;

}
