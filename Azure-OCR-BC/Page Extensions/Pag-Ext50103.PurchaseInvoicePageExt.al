pageextension 50103 "Purchase Invoice Ext" extends "Purchase Invoices"
{
    actions
    {
        addafter("&Invoice")
        {
            action(OCRInvoice)
            {
                Caption = '📸 Screenshot → Invoice';
                Image = "Invoicing-MDL-RegisterPayment";
                ApplicationArea = All;
                trigger OnAction()
                var
                    InvoiceOCR: Codeunit "AI Invoice OCR";
                begin
                    InvoiceOCR.UploadAndProcessInvoice();
                end;
            }
        }
    }
}
