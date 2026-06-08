pageextension 50102 "Sale Order List" extends "Sales order list"
{
    actions
    {
        addlast(processing)
        {
            // action(ProcessText)
            // {
            //     Caption = 'Create SO from Text';

            //     trigger OnAction()
            //     var
            //         AIHelper: Codeunit "Azure OpenAI Helper";
            //         InputText: Text;
            //     begin
            //         InputText := 'Paste your order here';
            //         AIHelper.Run(InputText);
            //     end;
            // }
            // action(ExtractFromDocument)
            // {
            //     ApplicationArea = All;
            //     Caption = 'Extract from Document';
            //     Image = Import;
            //     ToolTip = 'Use AI to extract sales order data from a document';

            //     trigger OnAction()
            //     var
            //         AIUploadPage: Page "AI Document Upload";
            //         OpenAIHelper: Codeunit "Azure OpenAI Helper";
            //         DocumentText: Text;
            //     begin
            //         // 🔹 Open upload page
            //         if AIUploadPage.RunModal() = Action::OK then begin
            //             DocumentText := AIUploadPage.GetDocumentText();

            //             if DocumentText = '' then begin
            //                 Message('No document text found.');
            //                 exit;
            //             end;

            //             // 🔹 Call full AI flow (API + Parse + Create Order)
            //             OpenAIHelper.Run(DocumentText);
            //         end;
            //     end;
            // }
            action("Test FDF")
            {
                ApplicationArea = All;
                // Caption = 'Test AI Order';

                trigger OnAction()
                var
                    AIHelper: Codeunit "Azure OpenAI Helper";
                begin
                    AIHelper.UploadAndProcessFile();
                end;
            }
        }
    }
}
