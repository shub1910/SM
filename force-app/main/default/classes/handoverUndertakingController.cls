/*
 * Name:  handoverUndertakingController.apxc
 * Author: Sujata.Moharana@dxfuturetech.com
 * Description: this is a controller class to call the drawloop method , which generated Handover Undertaking Notice.
 * Created Date:  22 April 2025
 * Last modified Date:
 * 
 * */




public class handoverUndertakingController {
public handoverUndertakingController() {

    }
@AuraEnabled(cacheable=true)
    public static String getCaseNGenerateUndertaking(String caseId){
        System.debug('caseId ::::: '+caseId);
        Set<Id> caseIdSet = new Set<Id>();
        caseIdSet.add((Id)caseId);
        String result = 'error';
        Map<Id,Customer_Unit__c> customerUnitMap;
        String templateName = '';
        Case caseRec = new Case();
        Set<Id> customerUnitIdList = new Set<Id>();
        try {
           
            caseRec = [SELECT Id, New_Customer_Unit__c, New_Customer_Unit__r.Project__r.Project_Code__c, New_Customer_Unit__r.Inventory__r.Unit_Type__c, 
                        New_Customer_Unit__r.Building__r.Building_Code__c, 
                        Existing_Customer_Unit__c, Existing_Customer_Unit__r.Project__r.Project_Code__c, Existing_Customer_Unit__r.Inventory__r.Unit_Type__c, 
                        Existing_Customer_Unit__r.Building__r.Building_Code__c, Is_SPA_Generated__c, Sales_Booking__c,
                        RecordType.DeveloperName FROM Case WHERE Id= :caseId];
            

                String customerUnitId = '';
                                if(caseRec.RecordType.DeveloperName == 'Handover' && caseRec.New_Customer_Unit__c != NULL){
                    customerUnitId = caseRec.New_Customer_Unit__c;
                } else {
                    customerUnitId = caseRec.Existing_Customer_Unit__c;
                }
                customerUnitMap = new Map<Id,Customer_Unit__c>([SELECT Id, Sales_Booking__r.Project__r.Project_Code__c, Sales_Booking__r.Name,
                                                                Building__r.Building_Code__c, POP_Token_Amount__c, DP_Balance_to_Pay__c,
                                                                Project__c, Project__r.Project_Code__c,Sales_Booking__c,Floor_Code__c,
                                                                Registration_Date__c,Building_Name__c,Sellable_Area_Number_SQM__c, 
                                                                VAT_Amount__c, VAT_Rate__c, Outstanding_DP_Amount__c,
                                                                Plot_Area_in_Square_Meter__c,Selling_Price_Number__c,Down_payment_amount__c,
                                                                Token_Amount_Number__c,Anticipated_Completion_Date__c,Registration_Fees_Number__c,
                                                                Selling_Price_Inclusive_VAT__c,Registration_Percent__c,Agency_Available_Symbol__c,
                                                                Agency_Name__c,Authorized_Person_Name__c,Unit_Type__c,Plot_No__c,Sellable_Area_Number_Sqft__c,
                                                                Master_Community__c,Net_Amount_Number__c,Customer_Unit_Code__c,Selling_price_in_words__c,
                                                                Discount_Amount_Number__c,
                                                                Inventory__c,
                                                                Inventory__r.No_of_Bedrooms__c,
                                                                Inventory__r.Unit_Name__c,
                                                                Inventory__r.Unit_Type__c,
                                                                Inventory__r.Unit_Code__c,
                                                                Inventory__r.Unit_View__c,
                                                                Inventory__r.Saleable_Area_sq_ft__c,
                                                                Inventory__r.Plot_Area_in_Square_Feet__c,
                                                                Inventory__r.Unit_Price_Number__c,
                                                                Inventory__r.Anticipated_Completion_Date__c,
                                                                Inventory__r.Area_sqmt1__c,
                                                                Inventory__r.Terrace_Area_Sqmt1__c,
                                                                Inventory__r.Saleable_Area_sqmt__c,
                                                                Inventory__r.Total_Built_up_Area_Sqft__c,
                                                                Inventory__r.Gross_Floor_Area_sqft__c,
                                                                Inventory__r.Plot_Area_in_Square_Meter__c,
                                                                Inventory__r.Internal_Area_Common_Area__c,
                                                                Inventory__r.Built_Up_area__c,
                                                                Inventory__r.Unit_Category__c,
                                                                Inventory__r.Project__r.Name,
                                                                Inventory__r.Floor_Plan_1_URL__c,
                                                                Inventory__r.Floor_Plan_1_Size__c,
                                                                Inventory__r.Floor_Plan_2_URL__c,
                                                                Inventory__r.Floor_Plan_2_Size__c,
                                                                Inventory__r.Floor_Plan_3_URL__c,
                                                                Inventory__r.Floor_Plan_3_Size__c,
                                                                Inventory__r.Floor_Plan_4_URL__c,
                                                                Inventory__r.Floor_Plan_4_Size__c,
                                                                Inventory__r.Plot_Plan_Size__c,
                                                                Inventory__r.Unit_Plan_URL__c,
                                                                Inventory__r.Parking_slot__c,
                                                                Inventory__r.Unit_Plan_Size__c
                                                                FROM Customer_Unit__c
                                                                WHERE Status__c != 'Cancelled' AND Id=: customerUnitId]);
                system.debug('customerUnitMap ::::: '+ customerUnitMap);

                if(!customerUnitMap.isEmpty() ){
                                       
                    //CreateDrawloopDoc.createDoc(caseIdSet, customerUnitMap.values()[0].Sales_Booking__r.Project__r.Project_Code__c, null,null,'Handover Undertaking');
                    createFileFuture(caseRec.Id, caseRec.Sales_Booking__c, customerUnitMap.values()[0].Id);                     
                }
            
            result = 'success';
        } catch (Exception e) {
            System.debug('exception ::::: '+ e.getLineNumber() + ' '+ e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
    
    @future(callout=true)
    public static void createFileFuture(String caseId, String salesBookingId, String cuId){
        PageReference pdfPage = Page.generatehandoverundertaking; // Replace YourVisualforcePage with the actual page name
        pdfPage.getParameters().put('id', cuId);
        pdfPage.setRedirect(true);
        
        ContentVersion cv = new ContentVersion(
            Title = 'Handover Undertaking',
            PathOnClient = 'Handover Undertaking.pdf',
            VersionData = Test.isRunningTest() ? Blob.valueOf('Test PDF Content') : pdfPage.getContentAsPDF(),
            Origin = 'C', Document_Type__c = 'Handover Undertaking'
        );
        insert cv;
        String conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1]?.ContentDocumentId;
        
        List<ContentDocumentLink> cdls = new List<ContentDocumentLink>();
        cdls.add(new ContentDocumentLink(
            ContentDocumentId = conDocId, LinkedEntityId = caseId,
            ShareType = 'V', Visibility = 'AllUsers'
        ));
        cdls.add(new ContentDocumentLink(
            ContentDocumentId = conDocId, LinkedEntityId = cuId,
            ShareType = 'V', Visibility = 'AllUsers'
        ));
        
        insert cdls;
        
    }
}