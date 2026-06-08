pageextension 50122 "Item Ledger Entry Ext" extends "Item Ledger Entries"
{
    layout
    {

    }
    actions
    {
        addafter("&Application")
        {

            action("Calculate Total Slow")
            {
                ApplicationArea = all;
                Promoted = true;
                PromotedCategory = New;
                trigger OnAction()
                begin
                    CalculateQty_Ineffecient();
                end;
            }
            action("Calculate Qty Optimized")
            {
                ApplicationArea = all;
                Promoted = true;
                PromotedCategory = New;
                trigger OnAction()
                begin
                    CalculateQty_Optimized();
                end;
            }

        }
    }
    procedure CalculateQty_Ineffecient()
    var
        ILE: Record "Item Ledger Entry";
        ILEQTY: Decimal;
    begin
        ILE.Reset();
        ILE.SetRange("Entry Type", ILE."Entry Type"::Sale);
        if ILE.FindFirst() then begin
            repeat
                ILEQTY += ILE.Quantity;
            until ILE.Next() = 0;
        end;
        Message('Item Ledger Entry Qty is %1', ILEQTY);
    end;

    procedure CalculateQty_Optimized()
    var
        ILE: Record "Item Ledger Entry";
        ILEQTY: Decimal;
    begin
        ILE.Reset();
        ILE.SetRange("Entry Type", ILE."Entry Type"::Sale);
        ILE.SetLoadFields(Quantity);
        if ILE.FindFirst() then begin
            repeat
                ILEQTY += ILE.Quantity;
            until ILE.Next() = 0;
        end;
        Message('Item Ledger Entry Qty is %1', ILEQTY);
    end;
}
