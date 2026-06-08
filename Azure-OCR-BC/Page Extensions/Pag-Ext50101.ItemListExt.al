pageextension 50101 "Item List Ext" extends "Item List"
{
    actions
    {
        addfirst(processing)
        {
            action(GetFakeProduct)
            {
                ApplicationArea = All;
                Caption = 'Get Fake Product Price';
                Promoted = true;
                PromotedCategory = Process;
                Image = Import;

                trigger OnAction()
                var
                    Client: HttpClient;
                    Headers: HttpHeaders;
                    Response: HttpResponseMessage;
                    ResponseText: Text;
                    JsonObj: JsonObject;
                    PriceToken: JsonToken;
                    TitleToken: JsonToken;
                    ProductUrl: Text;
                    NewItem: Record Item;
                begin
                    ProductUrl := 'https://fakestoreapi.com/products/1';

                    // Add User-Agent to avoid 403 error
                    Client.DefaultRequestHeaders.Add('User-Agent', 'Dynamics 365 Business Central');

                    if Client.Get(ProductUrl, Response) then begin
                        if Response.IsSuccessStatusCode() then begin
                            Response.Content.ReadAs(ResponseText);

                            if JsonObj.ReadFrom(ResponseText) then begin
                                // 1. Get Values
                                JsonObj.Get('title', TitleToken);
                                JsonObj.Get('price', PriceToken);

                                // 2. Create New Item
                                NewItem.Init();
                                NewItem.Insert(true); // Generates next "No."

                                // 3. Set Fields
                                NewItem.Description := CopyStr(TitleToken.AsValue().AsText(), 1, 100);
                                NewItem."Unit Price" := PriceToken.AsValue().AsDecimal();
                                NewItem."Base Unit of Measure" := 'PCS';
                                NewItem.Modify(); // Save

                                // 4. Ask to Open
                                if Confirm('Success! New Item Created: %1.\n\nDo you want to open it now?', true, NewItem."No.") then
                                    Page.Run(Page::"Item Card", NewItem);
                            end;
                        end else begin
                            Error('Failed to get product. Status: %1', Response.HttpStatusCode());
                        end;
                    end;
                end;

            }
        }
    }
}
