page 50100 "AI Document Upload"
{
    PageType = StandardDialog;
    Caption = 'Extract Sales Order from Document';

    layout
    {
        area(Content)
        {
            group(DocumentInput)
            {
                Caption = 'Paste your document text below';
                field(DocumentText; DocumentText)
                {
                    ApplicationArea = All;
                    MultiLine = true;
                    ShowCaption = false;
                }
            }
        }
    }

    var
        DocumentText: Text;

    procedure GetDocumentText(): Text
    begin
        exit(DocumentText);
    end;
}
