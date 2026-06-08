table 50121 "API Table"
{
    // What the user sees as the table name in the UI
    Caption = 'Demo Table';

    // Marks data as customer-specific (good practice for production data)
    DataClassification = CustomerContent;
    // Fields shown in captions/lookups
    DataCaptionFields = id, employee_name;

    fields
    {
        // Primary key field: unique identifier for each employee
        field(1; id; Integer)
        {
            Caption = 'ID';
        }

        // Employee name text field (max 100 characters)
        field(2; employee_name; Text[100])
        {
            Caption = 'Employee Name';
        }

        // Employee salary as Decimal (use appropriate precision/rounding in pages/reports)
        field(3; employee_salary; Decimal)
        {
            Caption = 'Employee Salary';
        }

        // Employee age as Integer
        field(4; employee_age; Integer)
        {
            Caption = 'Employee Age';
        }
    }

    keys
    {
        // Primary key on "id"
        key(PK; id)
        {
            Clustered = true;
        }
    }
}
