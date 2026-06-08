// pageextension 50121 CustomerListExt extends "Customer List"
// {
//     actions
//     {
//         addfirst(Reports)
//         {
//             action("Get API")
//             {
//                 ApplicationArea = all;
//                 Promoted = true;
//                 PromotedCategory = Report;
//                 PromotedIsBig = true;

//                 trigger OnAction()
//                 var
//                     GetAPI: Codeunit ThirdPartyIntegration;
//                 begin
//                     GetAPI.GetAPI();
//                 end;
//             }
//             action("Post API")
//             {
//                 ApplicationArea = all;
//                 Promoted = true;
//                 PromotedCategory = Report;
//                 PromotedIsBig = true;
//                 Image = Post;

//                 trigger OnAction()
//                 var
//                     GetAPI: Codeunit ThirdPartyIntegration;
//                 begin
//                     GetAPI.PostToJSONPlaceholder();
//                 end;
//             }
//         }
//     }
// }