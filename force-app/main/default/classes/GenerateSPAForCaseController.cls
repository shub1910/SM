public with sharing class GenerateSPAForCaseController {
    public static boolean isFuture = false;
    public GenerateSPAForCaseController() {
    }

    @AuraEnabled(cacheable=true)
    public static String getCustomerUnitsAndGenerateSPA(String caseId){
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
                        Existing_Customer_Unit__r.Building__r.Building_Code__c, Is_SPA_Generated__c,
                        RecordType.DeveloperName FROM Case WHERE Id= :caseId];
            

                String customerUnitId = '';
                if((caseRec.RecordType.DeveloperName == 'Assignment' || caseRec.RecordType.DeveloperName == 'Upgrade_Downgrade') && caseRec.New_Customer_Unit__c != NULL){
                    customerUnitId = caseRec.New_Customer_Unit__c;
                } else if((caseRec.RecordType.DeveloperName == 'Addition_of_Joint_Buyer' 
                          || caseRec.RecordType.DeveloperName == 'Deletion_of_Joint_Buyer') && caseRec.Is_SPA_Generated__c == true){
                    customerUnitId = null;
                }else {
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
                    // List<Buyer__c> buyerList = [SELECT Id,Name,Buyer_Type__c,Primary_Party__c,First_Name_Arabic__c,Title__c,
                    //                         Arabic_Last_Name__c,Nationality__c,Passport_Number__c,Arabic_Nationality__c,
                    //                         Email__c,Mobile_Phone__c,Country_of_Residence__c,Arabic_Country_of_Residence__c,
                    //                         City__c,City_Arabic__c,Address_Line_1__c,Address_Line_1_Arabic__c,
                    //                         Address_Line_2__c,Address_Line_2_Arabic__c,National_ID__c,Arabic_Company_Name__c,Company_Registration_Place__c,
                    //                         Arabic_Company_Registration_Place__c,Trade_License_Number__c,Passport_Expiry_Date__c,Gender__c,Date_of_Birth__c,Visa_Number__c,
                    //                         Visa_Expiry_Date__c,Country_of_Registration__c,Company_Registration_Date__c,Trade_License_Expiry_Date__c
                    //                         FROM Buyer__c 
                    //                         WHERE Sales_Booking__c =: customerUnitMap.values()[0].Sales_Booking__c];
                    
                    // if(buyerList != NULL && buyerList.size() > 0){
                    //     List<Document_Generation_Templates__mdt> docGenTemplateList = [SELECT Project_Code__c, Type_of_Document__c, 
                    //                                     Unit_Type__c, Unit_Category__c, Building_Code__c, Buyer_Type__c
                    //                                     FROM Document_Generation_Templates__mdt 
                    //                                     WHERE Project_Code__c =: customerUnitMap.values()[0].Sales_Booking__r.Project__r.Project_Code__c 
                    //                                     AND Type_of_Document__c = 'SPA' AND Buyer_Type__c =: buyerList[0].Buyer_Type__c];

                    //     for(Customer_Unit__c cuRec : customerUnitMap.values()){                      
                    //         for(Document_Generation_Templates__mdt drawloopId : docGenTemplateList){
                    //             if(drawloopId.Buyer_Type__c == buyerList[0].Buyer_Type__c){
                    //                 if(drawloopId.Unit_Type__c == cuRec.Inventory__r.Unit_Type__c && drawloopId.Unit_Category__c != NULL && cuRec.Inventory__r.Unit_Category__c != NULL && cuRec.Inventory__r.Unit_Category__c.contains(drawloopId.Unit_Category__c) && drawloopId.Building_Code__c == cuRec.Building__r.Building_Code__c){
                    //                     System.debug('inside first If ');
                    //                     templateName = drawloopId.AWS_Template_Name__c;
                    //                     if(!Test.isRunningTest()) break;
                    //                 }

                    //                 if(drawloopId.Unit_Type__c == cuRec.Inventory__r.Unit_Type__c && (drawloopId.Unit_Category__c == '' || drawloopId.Unit_Category__c == null) && (drawloopId.Building_Code__c == '' || drawloopId.Building_Code__c == null)){
                    //                     System.debug('inside second If ');
                    //                     templateName = drawloopId.AWS_Template_Name__c;
                    //                     if(!Test.isRunningTest()) break;
                    //                 }

                    //                 if(drawloopId.Unit_Category__c != NULL && cuRec.Inventory__r.Unit_Category__c != NULL && cuRec.Inventory__r.Unit_Category__c.contains(drawloopId.Unit_Category__c) && (drawloopId.Unit_Type__c == '' || drawloopId.Unit_Type__c == null) && (drawloopId.Building_Code__c == '' || drawloopId.Building_Code__c == null)){
                    //                     System.debug('inside third If ');
                    //                     templateName = drawloopId.AWS_Template_Name__c;
                    //                     if(!Test.isRunningTest()) break;
                    //                 }
                                
                    //                 if(drawloopId.Building_Code__c == cuRec.Building__r.Building_Code__c && (drawloopId.Unit_Type__c == '' || drawloopId.Unit_Type__c == null) && (drawloopId.Unit_Category__c == '' || drawloopId.Unit_Category__c == null) ){
                    //                     System.debug('inside fourth If ');
                    //                     templateName = drawloopId.AWS_Template_Name__c;
                    //                     if(!Test.isRunningTest()) break;
                    //                 }
                    //                 if((drawloopId.Unit_Type__c == '' || drawloopId.Unit_Type__c == NULL) && (drawloopId.Building_Code__c == '' || drawloopId.Building_Code__c == NULL) && (drawloopId.Unit_Category__c == '' || drawloopId.Unit_Category__c == null) && String.isBlank(templateName)){
                    //                     System.debug('inside fifth If ');
                    //                     templateName = drawloopId.AWS_Template_Name__c;
                    //                 }
                    //             } else {
                    //                 if((drawloopId.Unit_Type__c == '' || drawloopId.Unit_Type__c == NULL) && (drawloopId.Building_Code__c == '' || drawloopId.Building_Code__c == NULL) && (drawloopId.Unit_Category__c == '' || drawloopId.Unit_Category__c == null) && String.isBlank(templateName)){
                    //                     System.debug('inside fifth If ');
                    //                     templateName = drawloopId.AWS_Template_Name__c;
                    //                 }
                    //             }
                    //         }
                    //         GenerateSPA_AWS.fetchSalesBooking(cuRec, buyerList, templateName,caseRec.Id);
                    //     }
                    // }
                    if(isFuture == false){
                        CreateDrawloopDoc.createDoc(caseIdSet, customerUnitMap.values()[0].Sales_Booking__r.Project__r.Project_Code__c, null,null,'Case SPA');
                        isFuture = true;
                    }
                    
                }
            
            result = 'success';
        } catch (Exception e) {
            System.debug('exception ::::: '+ e.getLineNumber() + ' '+ e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
}