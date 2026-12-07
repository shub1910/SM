/**
* @File Name : CreateInvoiceController.cls
* @Description :
* @Author :
* @Last Modified By :
* @Last Modified On : July 3, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | July 3, 2025 |   | Initial Version
**/

public class CreateInvoiceController implements Queueable {
    
    public static Boolean byPassQuery = false;
    public List<String> dpPaymentTermIdList;
    public List<CreateInvoiceController.OtherChargeWrapper> otherChargeWrapperList;
    
    
    @AuraEnabled
    public static void LightningStudio(){
        System.debug('Lightning Studio');
    }
    
    //CreateInvoiceController.ProfromaInvoiveCreationFromInstallment('PaymentLineItemId');
    @AuraEnabled
    public static Result ProfromaInvoiveCreationFromInstallment(String PaymentLineItemId){
        Result resultRec = new Result();
        Map<id,id> resultMap = new Map<id,id>();
        System.debug('PaymentLineItemId ::::: '+PaymentLineItemId);
        
        try {
            resultMap = ProfromaInvoiveCreationFromInstallment(new List<String>{PaymentLineItemId},true);
            List<Id> ids = new List<Id>(resultMap.values());
            
            if(resultMap!=null && resultMap.size()>0){
                resultRec.responseMsg =  'success' ;
                resultRec.IdOrErrorMsg = ids[0];
                resultRec.recId = ids[0] ;
            }else{
                resultRec.responseMsg =  'fail' ;
                resultRec.IdOrErrorMsg = 'Invoice creation failed';
            }
            
        } catch (Exception e) {
            //throw new AuraHandledException(e.getMessage());
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg = e.getMessage();
            //return resultRec;
        }
        return resultRec;
    }
    
    public static Map<id,id> ProfromaInvoiveCreationFromInstallment(List<String> PaymentLineItemIdLst, Boolean isActual){
        return ProfromaInvoiveCreationFromInstallment(PaymentLineItemIdLst, isActual, null, null);
    }
    
    // Added By Akshay - Overloaded method to accept PLI to SubType mapping
    public static Map<id,id> ProfromaInvoiveCreationFromInstallment(List<String> PaymentLineItemIdLst, Boolean isActual, Map<Id, String> pliIdToSubTypeMap, Map<Id, String> pliIdToCaseIdMap){ 
        Map<id,id> InstallmentInvoiveIdMap = new Map<id,id>();
        String query ='';
        
        List<Invoice__c> invListToInsert = new List<Invoice__c>();
        List<Invoice__c> perfomaListToUpdate = new List<Invoice__c>();
        List<Invoice_Item__c> InvoiceItemListToInsert = new List<Invoice_Item__c>();
        List<Payment_Line_Item__c> plRecordsToUpdate = new List<Payment_Line_Item__c>();
        Set<Id> failedPaymentTermsIdSet = new Set<Id>();
        
        system.debug('PaymentLineItemIdLst>>'+PaymentLineItemIdLst);
        List<Id> paymentLineIdList = new List<Id>();
        for(String paymentListId :PaymentLineItemIdLst) {
            paymentLineIdList.add(Id.valueOf(paymentListId));
        }
        system.debug('paymentLineIdList>>'+paymentLineIdList);
        if(paymentLineIdList!=null && paymentLineIdList.size() > 0 && !byPassQuery){
            
            query = 'SELECT Id, Name, Payment_Date__c, Milestone__c, Milestone__r.Type__c, Milestone__r.Name, Milestone__r.Event_Type__c, Installment__c,Final_Amount__c, ' +
                'Milestone__r.Days__c, Milestone__r.Months__c, Invoice_Generated__c, VAT__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c,porformaInvoiceGenerationFailed__c, ' +
                'Invoice_Status__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Sales_Booking__c, Due_Amount_Number__c,VAT_Rate__c, Payment_Milestone_Name__c,actualInvoiceGenerationFailed__c, ' +
                'Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c,isProformaInvoiceGenerated__c, ' +
                'Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, Paid_Amount_Number__c, Selected_Payment_Plan__r.Customer_Unit__c,Selected_Payment_Plan__r.Is_Furniture_Package__c,Selected_Payment_Plan__r.Furniture_Package__c,'+
                '(SELECT Id, Name, Sync_Invoice_to_Oracle__c, Payment_Term__r.Invoice_Generated__c,Invoice_Category__c,Auto_created_by_Batch__c,Payment_Term__r.Payment_Date__c,Due_Amount_Inclusive_VAT__c, Customer_Unit__c FROM Invoices__r WHERE Invoice_Status__c != \'Canceled\')' +
                'FROM Payment_Line_Item__c WHERE  Selected_Payment_Plan__r.Is_Active__c = true AND '+
                ' Selected_Payment_Plan__r.Customer_Unit__r.Unit_Active__c = \'Yes\' and id in:paymentLineIdList '+
                ' AND (Selected_Payment_Plan__r.Sales_Booking__r.Token_Acknowledgement__c=true OR Selected_Payment_Plan__r.Sales_Booking__r.Is_Migrated__c=true) and Due_Amount_Number__c > 0';
            
            System.debug('Inside Start query11 '+query);
            
        } else if(byPassQuery) {
            query = 'SELECT Id, Name, Payment_Date__c, Milestone__c, Milestone__r.Type__c, Milestone__r.Name, Milestone__r.Event_Type__c, Installment__c,Final_Amount__c, ' +
                'Milestone__r.Days__c, Milestone__r.Months__c, Invoice_Generated__c, VAT__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c,porformaInvoiceGenerationFailed__c, ' +
                'Invoice_Status__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Sales_Booking__c, Due_Amount_Number__c,VAT_Rate__c, Payment_Milestone_Name__c,actualInvoiceGenerationFailed__c, ' +
                'Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c,isProformaInvoiceGenerated__c, ' +
                'Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, Paid_Amount_Number__c, Selected_Payment_Plan__r.Customer_Unit__c,Selected_Payment_Plan__r.Is_Furniture_Package__c,Selected_Payment_Plan__r.Furniture_Package__c,'+
                '(SELECT Id, Name, Sync_Invoice_to_Oracle__c, Payment_Term__r.Invoice_Generated__c,Invoice_Category__c,Auto_created_by_Batch__c,Payment_Term__r.Payment_Date__c,Due_Amount_Inclusive_VAT__c, Customer_Unit__c FROM Invoices__r WHERE Invoice_Status__c != \'Canceled\')' +
                'FROM Payment_Line_Item__c WHERE Id IN :paymentLineIdList  AND Due_Amount_Number__c > 0';
            
            System.debug('Inside Start query elseif '+query);
        }
        
        List<Payment_Line_Item__c> paymentTermList = Database.query(query);   
        System.debug('paymentTermList>>'+ paymentTermList);  
        System.debug('new debug');
        Map<Id,Payment_Line_Item__c> paymentTermRecordsMap = new Map<Id,Payment_Line_Item__c>(paymentTermList);
        
        for(Payment_Line_Item__c pli : paymentTermList) {
            Invoice__c invoiceRec = new Invoice__c();
            invoiceRec.Invoice_Type__c = 'Invoice';
            invoiceRec.Sales_Booking__c = pli.Selected_Payment_Plan__r.Sales_Booking__c;
            invoiceRec.Currency__c = (pli.Selected_Payment_Plan__r.Sales_Booking__c != null && pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__c != null) ? pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c : pli.Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c;
            invoiceRec.Installment_No__c = pli.Installment__c;
            if(pli.Selected_Payment_Plan__r.Is_Furniture_Package__c == true) {
                //invoiceRec.Invoice_Description__c =pli.Installment__c=='DP'?'DP-Furniture Pack':'Installment-Furniture Pack';  
                invoiceRec.Invoice_Description__c = 'Furniture Pack';
            }
            else {
                invoiceRec.Invoice_Description__c =pli.Installment__c=='DP'?'DP':'Installment';
            }
            invoiceRec.Customer_Unit__c = pli.Selected_Payment_Plan__r.Customer_Unit__c;
            invoiceRec.Payment_Term__c = pli.Id;
            invoiceRec.Invoice_Due_Date__c = pli.Payment_Date__c;
            invoiceRec.Invoice_Category__c = (isActual == false) ? 'Proforma' : 'Actual';
            invoiceRec.Validated__c =(isActual == true) ? true : false;
            invoiceRec.Billing_Date__c = (isActual == true) ? System.today() : (pli.Payment_Date__c<System.today()?System.today():pli.Payment_Date__c);
                invoiceRec.GL_Date__c = (isActual == true) ? System.today() : (pli.Payment_Date__c<System.today()?System.today():pli.Payment_Date__c);
                    invoiceRec.overdued__c  = pli.Payment_Date__c < System.today() ? true: false;
            if(isCase) {
                invoiceRec.Is_Accelerated_Payment__c = isCase;
            }
            if(System.isBatch()) {
                invoiceRec.Auto_created_by_Batch__c = true;
            }
            // Added By Akshay - Stamp SubType__c directly on invoice creation
            if(pliIdToSubTypeMap != null && pliIdToSubTypeMap.containsKey(pli.Id)) {
                invoiceRec.SubType__c = pliIdToSubTypeMap.get(pli.Id);
            }
            if(pliIdToCaseIdMap != null && pliIdToCaseIdMap.containsKey(pli.Id)) {
                invoiceRec.Case__c = pliIdToCaseIdMap.get(pli.Id);
            }
            //transaction type will be added on beforeInsert trigger.
            if((isActual && pli.Invoice_Generated__c == true) ||
               (!isActual && pli.isProformaInvoiceGenerated__c == true)){
                system.debug('Do not do any operation');
            }
            else if(isActual && pli.Invoice_Generated__c == false && pli.isProformaInvoiceGenerated__c == true){
                for (Invoice__c inv : pli.Invoices__r) {
                    if(inv.Invoice_Category__c == 'Proforma'){
                        inv.GL_Date__c = System.today();
                        inv.Billing_Date__c = System.today();
                        inv.Invoice_Due_Date__c = pli.Payment_Date__c;
                        inv.Invoice_Category__c = 'Actual';
                        inv.Validated__c = true;
                        inv.overdued__c  = pli.Payment_Date__c < System.today() ? true: false;
                        // Added By Akshay - Stamp SubType__c on existing Proforma conversion
                        if(pliIdToSubTypeMap != null && pliIdToSubTypeMap.containsKey(pli.Id)) {
                            inv.SubType__c = pliIdToSubTypeMap.get(pli.Id);
                        }
                        perfomaListToUpdate.add(inv);   
                    }
                }
            }else{
                invListToInsert.add(invoiceRec);   
            }
            
        }    
        
        //Invoice insert
        System.debug('invListToInsert @@@@' + invListToInsert);
        System.debug('invListToInsertsize @@@@' + invListToInsert.size());
        
        // Added By Akshay - Acquire exclusive lock on Customer Unit to prevent UNABLE_TO_LOCK_ROW exception 
        // caused by asynchronous CustomerUnitUtility updates overlapping with this queueable job
        Set<Id> customerUnitIdsToLock = new Set<Id>();
        for (Invoice__c inv : invListToInsert) {
            if (inv.Customer_Unit__c != null) {
                customerUnitIdsToLock.add(inv.Customer_Unit__c);
            }
        }
        for (Invoice__c inv : perfomaListToUpdate) {
            if (inv.Customer_Unit__c != null) {
                customerUnitIdsToLock.add(inv.Customer_Unit__c);
            }
        }
        if (!customerUnitIdsToLock.isEmpty()) {
            try {
                // Waits up to 10 seconds for conflicting transactions to release the lock
                List<Customer_Unit__c> lockedCUs = [SELECT Id FROM Customer_Unit__c WHERE Id IN :customerUnitIdsToLock FOR UPDATE];
            } catch (Exception e) {
                System.debug('Could not acquire FOR UPDATE lock on Customer Units: ' + e.getMessage());
            }
        }
        
        if(invListToInsert.size() > 0){
            Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
            List<Database.SaveResult> srs  = database.insert(invListToInsert, false);
            for(Integer i = 0; i < srs.size(); i++){
                if(!srs[i].isSuccess()){
                    errors.put(invListToInsert[i].Payment_Term__c , srs[i].getErrors());
                    failedPaymentTermsIdSet.add(invListToInsert[i].Payment_Term__c);
                }  
                else{
                    InstallmentInvoiveIdMap.put(invListToInsert[i].Payment_Term__c, invListToInsert[i].id);
                } 
            }
            if(!errors.isEmpty() || Test.isRunningTest())  Logger.exceptionMultipleRecords(errors, 'Invoice creation falid for Payment Terms', 'ProfromaInvoiveCreationFromInstallment', 'ProfromaInvoiveCreationFromInstallment');
        }
        
        
        // Update converted proformas
        if(perfomaListToUpdate.size() > 0){
            Map<Id, List<Database.Error>> updateErrors = new Map<Id, List<Database.Error>>();
            List<Database.SaveResult> updateResults = Database.update(perfomaListToUpdate, false);
            for(Integer i = 0; i < updateResults.size(); i++){
                if(!updateResults[i].isSuccess()){
                    updateErrors.put(perfomaListToUpdate[i].Id , updateResults[i].getErrors());
                    failedPaymentTermsIdSet.add(perfomaListToUpdate[i].Payment_Term__c);
                } else {
                    InstallmentInvoiveIdMap.put(perfomaListToUpdate[i].Payment_Term__c, perfomaListToUpdate[i].Id);
                }
            }
            if(!updateErrors.isEmpty() || Test.isRunningTest())  Logger.exceptionMultipleRecords(updateErrors, 'Performa Convertion falid for Payment Terms', 'ProfromaInvoiveCreationFromInstallment', 'ProfromaInvoiveCreationFromInstallment');
        }
        
        
        // Create InvoiceItemLst
        for(Invoice__c inv : invListToInsert){
            if(!(failedPaymentTermsIdSet.contains(inv.Payment_Term__c))){
                
                Invoice_Item__c invoiceItemRec = new Invoice_Item__c();
                invoiceItemRec.Invoice__c = inv.Id;
                
                Decimal dueAmount = paymentTermRecordsMap.get(inv.Payment_Term__c).Due_Amount_Number__c != null ? paymentTermRecordsMap.get(inv.Payment_Term__c).Due_Amount_Number__c : 0.0;
                invoiceItemRec.VAT__c = paymentTermRecordsMap.get(inv.Payment_Term__c).VAT_Rate__c != null ? paymentTermRecordsMap.get(inv.Payment_Term__c).VAT_Rate__c : 0.0;
                invoiceItemRec.Due_Amount_Number__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Due_Amount_Number__c;
                //invoiceItemRec.Paid_Amount__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Paid_Amount_Number__c;
                invoiceItemRec.Description__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Payment_Milestone_Name__c;
                //invoiceItemRec.Item_Type__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Installment__c == 'DP' ? 'Payment plan Invoices' : 'Payment plan Invoices';
                if(paymentTermRecordsMap.get(inv.Payment_Term__c).Selected_Payment_Plan__r.Is_Furniture_Package__c == true) {
                    invoiceItemRec.Item_Type__c = 'Furniture Pack Invoice';
                }
                else {
                    invoiceItemRec.Item_Type__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Installment__c == 'DP' ? 'Payment plan Invoices' : 'Payment plan Invoices';
                }
                invoiceItemRec.Currency__c = inv.Currency__c;
                InvoiceItemListToInsert.add(invoiceItemRec);    
            }  
        }
        
        if(InvoiceItemListToInsert.size() > 0){
            Set<Id> invoiceItemIds = new Set<Id>();
            Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
            List<Database.SaveResult> srs  = database.insert(InvoiceItemListToInsert, false);
            for(Integer i = 0; i < srs.size(); i++){
                if (srs[i].isSuccess()) {
                    //  Store inserted record Id
                    invoiceItemIds.add(srs[i].getId());
                } else {
                    //  Store errors
                    errors.put(InvoiceItemListToInsert[i].Invoice__c, srs[i].getErrors());
                }
                
            }
            populateTransactionType(invoiceItemIds); 
            
            system.debug('2 errors>>'+errors);
            if(!errors.isEmpty() || Test.isRunningTest())  Logger.exceptionMultipleRecords(errors, 'Invoice Line creation falid for Payment Terms', 'ProfromaInvoiveCreationFromInstallment', 'ProfromaInvoiveCreationFromInstallment');
        }
        
        // Update PaymentPlan
        
        for(Payment_Line_Item__c pl : paymentTermList){
            if(!(failedPaymentTermsIdSet.contains(pl.Id))){
                if(isActual == false){
                    pl.isProformaInvoiceGenerated__c = true;
                    plRecordsToUpdate.add(pl);  
                }else if(isActual == true){
                    pl.Invoice_Generated__c = true;
                    plRecordsToUpdate.add(pl);  
                }     
            }else if(failedPaymentTermsIdSet.contains(pl.Id)){
                if(isActual == false){
                    pl.porformaInvoiceGenerationFailed__c = true;
                    plRecordsToUpdate.add(pl);  
                }else if(isActual == true){
                    pl.actualInvoiceGenerationFailed__c = true;
                    plRecordsToUpdate.add(pl);  
                }   
            }
        }
        System.debug('plRecordsToUpdate ==>' + JSON.serialize(plRecordsToUpdate));
        if(plRecordsToUpdate.size() > 0){
            String serializedPlRecords = JSON.serialize(plRecordsToUpdate);
            //if(!System.isBatch() && !System.isFuture() && !System.isQueueable()){  Commented by Komal s
            updatePaymentLineItemsAsync(serializedPlRecords);
            //}
        }
        
        
        return InstallmentInvoiveIdMap;
    }
    //new future method to prevent query 101 error
    //@future(callout=false) Commented by Komal s
    public static void updatePaymentLineItemsAsync(String serializedPlRecords) {
        try{
            List<Payment_Line_Item__c> plRecordsToUpdate = (List<Payment_Line_Item__c>) JSON.deserialize(serializedPlRecords, List<Payment_Line_Item__c>.class);
            if(plRecordsToUpdate != null && !plRecordsToUpdate.isEmpty()) {
                Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
                List<Database.SaveResult> srs = Database.update(plRecordsToUpdate, false);
                for(Integer i = 0; i < srs.size(); i++) {
                    if(!srs[i].isSuccess()) {
                        errors.put(plRecordsToUpdate[i].Id, srs[i].getErrors());
                    }
                }
                system.debug('Update errors>>>>'+errors);
            }
        }catch(Exception e){
            System.debug('Exception in future method updatePaymentLineItemsAsync: ' + e.getMessage());
        }
    }
    //new method for creating invoices from case-early settlement discount - Amar Mishra
    @AuraEnabled
    public static Result createInvoicesFromCase(Id caseId) {
        Result resultRec = new Result();
        List<Id> createdInvoiceIds = new List<Id>();
        Integer createdCount = 0;
        
        try {
            // Query for payment terms related to this case
            List<Payment_Line_Item__c> paymentTerms = [
                SELECT Id, Name, Payment_Date__c, Milestone__c, Milestone__r.Type__c, 
                Milestone__r.Name, Milestone__r.Event_Type__c, Installment__c,
                Final_Amount__c, VAT__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c,
                Invoice_Status__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Sales_Booking__c, 
                Due_Amount_Number__c, VAT_Rate__c, Payment_Milestone_Name__c,
                Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c,
                Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, 
                Paid_Amount_Number__c, Selected_Payment_Plan__r.Customer_Unit__c
                FROM Payment_Line_Item__c 
                WHERE Case__c = :caseId 
                AND Invoice_Generated__c = false
                AND Selected_Payment_Plan__r.Is_Active__c = true
                AND Selected_Payment_Plan__r.Customer_Unit__r.Unit_Active__c = 'Yes'
                AND (Selected_Payment_Plan__r.Sales_Booking__r.Token_Acknowledgement__c = true 
                     OR Selected_Payment_Plan__r.Sales_Booking__r.Is_Migrated__c = true)
            ];
            if (paymentTerms.isEmpty()) {
                resultRec.responseMsg = 'error';
                resultRec.IdOrErrorMsg = 'No eligible payment terms found for invoice creation';
                return resultRec;
            }
            //Map<Id, Id> invoiceMap = new Map<Id, Id>();
            List<String> paymentTermIds = new List<String>();
            for (Payment_Line_Item__c term : paymentTerms) {
                paymentTermIds.add(term.Id);
            }
            Map<Id, Id> invoiceMap = ProfromaInvoiveCreationFromInstallment(paymentTermIds, true);
            if(!invoiceMap.isEmpty()){
                createdInvoiceIds.addAll(invoiceMap.values());
                createdCount = invoiceMap.size();
                List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
                for (Id invoiceId : createdInvoiceIds) {
                    invoicesToUpdate.add(new Invoice__c(Id = invoiceId, Case__c = caseId));
                }
                update invoicesToUpdate;
                try {
                    Case caseToUpdate = new Case(Id = caseId, Create_Invoices_for_Early_Settlement__c = false);
                    update caseToUpdate;
                } catch (Exception ex) {
                    System.debug('Failed to update Case Create_Invoices_for_Early_Settlement__c field: ' + ex.getMessage());
                    
                }
                
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = createdCount + ' invoice(s) created successfully';
                resultRec.recId = createdInvoiceIds[0];
            }else{
                resultRec.responseMsg = 'error';
                resultRec.IdOrErrorMsg = 'Failed to create invoices';
            }
        }catch (Exception e) {
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg = 'Error: ' + e.getMessage();
            System.debug('Error creating invoices from case: ' + e.getMessage() + '\n' + e.getStackTraceString());
        }
        return resultRec;
    }
    
       
    @AuraEnabled
    public static Result invoiceCreationForOtherCharges(List<OtherChargeWrapper> otherChargeWrapperList) {
        system.debug('otherChargeWrapperList>>>'+otherChargeWrapperList);
        Result resultRec = new Result();
        List<Invoice__c> invoiceListToInsert = new List<Invoice__c>();
        List<Invoice_Item__c> invoiceItemListToInsert = new List<Invoice_Item__c>();
        List<String> chargeTypeList = new List<String>();
        List<String> categoryTypeList = new List<String>();
        Map<Id, Invoice__c> otherChargeToInvoiceMap = new Map<Id, Invoice__c>();
        Map<String, Map<String, OtherChargeWrapper>> custUnitToChargeTypeMap = new Map<String, Map<String, OtherChargeWrapper>>();
        //CHANGE (DLD): collections for the DLD duplicate check, which is based on Termination_Notice__c instead of Additional_Charges__c
        Set<Id> dldTerminationNoticeIds = new Set<Id>();
        Map<Id, Invoice__c> terminationNoticeToDldInvoiceMap = new Map<Id, Invoice__c>();
    
        try {
            for(OtherChargeWrapper objWrap : otherChargeWrapperList) {
                categoryTypeList.add(objWrap.category);
                if (!custUnitToChargeTypeMap.containsKey(objWrap.customerUnitId)) {
                    custUnitToChargeTypeMap.put(objWrap.customerUnitId, new Map<String, OtherChargeWrapper>());
                }
                Map<String, OtherChargeWrapper> chargeTypeMap = custUnitToChargeTypeMap.get(objWrap.customerUnitId);
                //CHANGE (DLD): collect Termination Notice Ids of DLD charges so existing DLD invoices can be queried in bulk
                if(objWrap.chargeType != null && objWrap.chargeType.containsIgnoreCase('DLD') && objWrap.terminationNoticeId != null) {
                    dldTerminationNoticeIds.add(objWrap.terminationNoticeId);
                }
                if(objWrap.chargeType.containsIgnoreCase('Oqood') || objWrap.chargeType.containsIgnoreCase('Registration')){
                    chargeTypeList.add('Oqood Transaction Fee');
                    chargeTypeList.add('Registration Fees');
                    chargeTypeMap.put(objWrap.chargeType, objWrap);
                    system.debug('chargeTypeMap>>'+chargeTypeMap);
                    OtherChargeWrapper objWrapRegistration = new OtherChargeWrapper();
                    objWrapRegistration.customerUnitId = objWrap.customerUnitId;
                    objWrapRegistration.category = objWrap.category;
                    objWrapRegistration.description = objWrap.description;
                    objWrapRegistration.chargeType = objWrap.chargeType.containsIgnoreCase('Oqood') ? 'Registration Fees': 'Oqood Transaction Fee';
                    system.debug('objWrapRegistration>>'+objWrapRegistration);
                    chargeTypeMap.put(objWrapRegistration.chargeType, objWrapRegistration);
                    system.debug('chargeTypeMap>>'+chargeTypeMap);
                }
                else {
                    chargeTypeMap.put(objWrap.chargeType, objWrap);
                    chargeTypeList.add(objWrap.chargeType);
                }
    
            }
            List<Customer_Unit_Other_Charges__c> otherChargesList = [SELECT Id, Charges_Name__c, Other_Charge__c, Amount__c, Type__c,
                                                                     Rate__c, VAT_Rate__c, Sales_Booking__c, Customer_Unit__c,
                                                                     Customer_Unit__r.Project__c, Customer_Unit__r.Project__r.Country__c,
                                                                     Customer_Unit__r.Project__r.Project_Currency__c,Immediate_Registration_fees__c,
                                                                     Exclude_Payable_VAT_Rate_on_Other_Charge__c
                                                                     FROM Customer_Unit_Other_Charges__c
                                                                     WHERE Customer_Unit__c IN : custUnitToChargeTypeMap.keyset()
                                                                     AND Charges_Name__c IN: chargeTypeList];
            if(otherChargesList != null && otherChargesList.size() > 0) {
                Map<Id,Customer_Unit_Other_Charges__c> mapOfIdToOtherCharge = new Map<Id,Customer_Unit_Other_Charges__c>(otherChargesList);
                for (Invoice__c existingInvoice : [
                    SELECT Id, Additional_Charges__c,Invoice_Category__c,Additional_Charges__r.Charges_Name__c
                    FROM Invoice__c
                    WHERE Additional_Charges__c IN :mapOfIdToOtherCharge.keyset()
                    AND Invoice_Category__c IN: categoryTypeList
                    AND cancelled__c = false
                ]) {
                    if (existingInvoice.Additional_Charges__c != null) {
                        otherChargeToInvoiceMap.put(existingInvoice.Additional_Charges__c, existingInvoice);
                    }
                }
    
                //CHANGE (DLD): query existing non-cancelled DLD invoices tagged to the same Termination Notice.
                //An invoice is treated as a "DLD invoice" if its item type is 'DLD Term Invoice' OR its linked charge name contains 'DLD',
                //so that other charge invoices (e.g. Admin fee) tagged to the same Termination Notice do not falsely block DLD creation.
                if(!dldTerminationNoticeIds.isEmpty()) {
                    for(Invoice__c existingDldInvoice : [
                        SELECT Id, Termination_Notice__c, Invoice_Item_type__c, Additional_Charges__r.Charges_Name__c
                        FROM Invoice__c
                        WHERE Termination_Notice__c IN :dldTerminationNoticeIds
                        AND cancelled__c = false
                    ]) {
                        Boolean isDldInvoice = existingDldInvoice.Invoice_Item_type__c == 'DLD Term Invoice'
                            || (existingDldInvoice.Additional_Charges__r != null
                                && existingDldInvoice.Additional_Charges__r.Charges_Name__c != null
                                && existingDldInvoice.Additional_Charges__r.Charges_Name__c.containsIgnoreCase('DLD'));
                        if(isDldInvoice) {
                            terminationNoticeToDldInvoiceMap.put(existingDldInvoice.Termination_Notice__c, existingDldInvoice);
                        }
                    }
                }
    
                List<String> includedFeesList = new List<String>{'Registration Fees', 'Administration Fees'};
                //CHANGE (DLD): prevents two DLD invoices for the same Termination Notice within this same call
                Set<Id> dldNoticesProcessedInThisCall = new Set<Id>();
                for(Customer_Unit_Other_Charges__c oc : otherChargesList) {
                    OtherChargeWrapper objOtherChargeWrapper = getOtherChargeWrapperBasedOnCustIdAndCharge(oc,custUnitToChargeTypeMap);
                    system.debug('objOtherChargeWrapper>>>'+objOtherChargeWrapper);
                    if(objOtherChargeWrapper != null) {
                        if (objOtherChargeWrapper.otherChargeIds != null
                            && !objOtherChargeWrapper.otherChargeIds.contains(oc.Id)) {
                            continue;
                        }
    
                        //CHANGE (Notary + DLD): route the duplicate check based on charge type
                        Boolean isNotaryCharge = objOtherChargeWrapper.chargeType != null
                            && objOtherChargeWrapper.chargeType.containsIgnoreCase('Notary');
                        Boolean isDldCharge = objOtherChargeWrapper.chargeType != null
                            && objOtherChargeWrapper.chargeType.containsIgnoreCase('DLD');
    
                        if(isDldCharge) {
                            //CHANGE (DLD): duplicate check is based on Termination_Notice__c on Invoice, NOT Additional_Charges__c
                            if(objOtherChargeWrapper.terminationNoticeId != null
                               && (terminationNoticeToDldInvoiceMap.containsKey(objOtherChargeWrapper.terminationNoticeId)
                                   || dldNoticesProcessedInThisCall.contains(objOtherChargeWrapper.terminationNoticeId))) {
                                resultRec.responseMsg = 'error';
                                resultRec.IdOrErrorMsg = 'Requested invoice already exists';
                                continue;
                            }
                            if(objOtherChargeWrapper.terminationNoticeId != null) {
                                dldNoticesProcessedInThisCall.add(objOtherChargeWrapper.terminationNoticeId);
                            }
                        }
                        else if(!isNotaryCharge) {
                            //CHANGE (Notary): Notary is fully excluded from the duplicate check - Notary invoices can be created multiple times.
                            //Existing Additional_Charges__c based duplicate check retained for all remaining charge types.
                            if(otherChargeToInvoiceMap.containsKey(oc.Id) && otherChargeToInvoiceMap.get(oc.Id) != null &&
                               otherChargeToInvoiceMap.get(oc.Id).Invoice_Category__c == objOtherChargeWrapper.category &&
                               otherChargeToInvoiceMap.get(oc.Id).Additional_Charges__r.Charges_Name__c == objOtherChargeWrapper.chargeType) {
                                   resultRec.responseMsg = 'error';
                                   resultRec.IdOrErrorMsg = 'Requested invoice already exists';
                                   continue;
                               }
                        }
    
                        Invoice__c objInv = new Invoice__c(
                            Invoice_Type__c = 'Invoice',
                            Sales_Booking__c = oc.Sales_Booking__c,
                            Currency__c = oc.Customer_Unit__r.Project__r.Project_Currency__c,
                            Invoice_Description__c = oc.Charges_Name__c,
                            Customer_Unit__c = oc.Customer_Unit__c,
                            Additional_Charges__c = oc.Id,
                            validated__c = true,
                            overdued__c  = true,
                            Invoice_Item_type__c = objOtherChargeWrapper.chargeType == 'Administration Fees' ? 'Admin fee Invoice' :
                            objOtherChargeWrapper.chargeType == 'Additional Car Parking Fees' ? 'Car Park Invoice' :
                            (objOtherChargeWrapper.chargeType == 'Oqood Transaction Fee' || objOtherChargeWrapper.chargeType == 'Registration Fees') ? 'Oqood Invoice' :
                            objOtherChargeWrapper.chargeType == 'DLD Notice' ? 'DLD Term Invoice' : objOtherChargeWrapper.chargeType,
                            Invoice_Category__c = objOtherChargeWrapper.category,
                            Invoice_Due_Date__c = System.today(),
                            GL_Date__c = System.today(),
                            Billing_Date__c = System.today()
                        );
                        if(objOtherChargeWrapper.terminationNoticeId != null) {
                            objInv.Termination_Notice__c = objOtherChargeWrapper.terminationNoticeId;
                        }
                        if(objOtherChargeWrapper.caseId != null) {
                            objInv.Case__c = objOtherChargeWrapper.caseId;
                        }
                        invoiceListToInsert.add(objInv);
                    }
                } //Registration Fees
                if(!invoiceListToInsert.isEmpty()) {
                    system.debug('invoiceListToInsert>>'+invoiceListToInsert.size());
    
                    // Added By Akshay - Acquire exclusive lock on Customer Unit to prevent UNABLE_TO_LOCK_ROW
                    Set<Id> otherChargesCUIdsToLock = new Set<Id>();
                    for (Invoice__c inv : invoiceListToInsert) {
                        if (inv.Customer_Unit__c != null) {
                            otherChargesCUIdsToLock.add(inv.Customer_Unit__c);
                        }
                    }
                    if (!otherChargesCUIdsToLock.isEmpty()) {
                        try {
                            List<Customer_Unit__c> lockedCUs = [SELECT Id FROM Customer_Unit__c WHERE Id IN :otherChargesCUIdsToLock FOR UPDATE];
                        } catch (Exception e) {
                            System.debug('Could not acquire FOR UPDATE lock on Customer Units in other charges: ' + e.getMessage());
                        }
                    }
    
                    insert invoiceListToInsert;
                    //Added by vikas 23-03 for new invoice structure
                    Map<String, List<Invoice_Item_Type_Mapping__mdt>> invoiceTypeAndItemMap = new Map<String, List<Invoice_Item_Type_Mapping__mdt>>();
                    for(Invoice_Item_Type_Mapping__mdt item: [SELECT Id, Active__c, Invoice_Type__c, Invoice_Item_Type__c, OC_Field__c,Charge_Name__c FROM Invoice_Item_Type_Mapping__mdt WHERE Active__c = TRUE]) {
                        if(!invoiceTypeAndItemMap.containsKey(item.Invoice_Type__c)) {
                            invoiceTypeAndItemMap.put(item.Invoice_Type__c, new List<Invoice_Item_Type_Mapping__mdt>());
                        }
                        invoiceTypeAndItemMap.get(item.Invoice_Type__c).add(item);
                    }
                    //Added till here by vikas 23-03 for new invoice structure
    
                    // Create Invoice Items
                    Set<Id> invoiceIds = new Set<Id>();
                    for(Invoice__c inv : invoiceListToInsert) {
                        invoiceIds.add(inv.Id);
                        Customer_Unit_Other_Charges__c otherCharge = mapOfIdToOtherCharge.get(inv.Additional_Charges__c);
                        OtherChargeWrapper objOtherChargeWrapper =  getOtherChargeWrapperBasedOnCustIdAndCharge(otherCharge,custUnitToChargeTypeMap);
                        //Added by vikas 23-03 for new invoice structure
    
                        String itemType = objOtherChargeWrapper.chargeType == 'Administration Fees' ? 'Admin fee Invoice':
                        objOtherChargeWrapper.chargeType == 'Additional Car Parking Fees' ? 'Car Park Invoice':
                        objOtherChargeWrapper.chargeType == 'Oqood Transaction Fee' ||  objOtherChargeWrapper.chargeType == 'Registration Fees' ? 'Oqood Invoice':
                        objOtherChargeWrapper.chargeType == 'DLD Notice' ? 'DLD Term Invoice':
                        otherCharge.Charges_Name__c;
    
                        if(invoiceTypeAndItemMap.containsKey(itemType)) {
                            for(Invoice_Item_Type_Mapping__mdt item: invoiceTypeAndItemMap.get(itemType)) {
                                Decimal dueAmount = item.OC_Field__c != NULL ? (Decimal)otherCharge.get(item.OC_Field__c) : otherCharge.Amount__c;
                                Decimal vatRate = otherCharge.VAT_Rate__c;
                                if (otherCharge.Exclude_Payable_VAT_Rate_on_Other_Charge__c
                                    && itemType == 'Car Park Invoice'
                                    && item.OC_Field__c == 'Immediate_Registration_fees__c') {
                                    vatRate = 0;
                                }
    
                                Invoice_Item__c invItem =  new Invoice_Item__c(
                                    Invoice__c = inv.Id,
                                    VAT__c = vatRate,
                                    Due_Amount_Number__c = dueAmount?.setScale(2, RoundingMode.HALF_UP),
                                    Description__c = objOtherChargeWrapper.description != '' ? objOtherChargeWrapper.description : otherCharge.Charges_Name__c,
                                    Item_Type__c = item.Invoice_Item_Type__c,
                                    Currency__c = inv.Currency__c,
                                    Charge_Name__c = item.Charge_Name__c
    
                                    //Immediate_Registration_fees__c = otherCharge.Immediate_Registration_fees__c
                                );
                                invoiceItemListToInsert.add(invItem);
                            }
    
                        }else {
                            Invoice_Item__c invItem =  new Invoice_Item__c(
                                Invoice__c = inv.Id,
                                VAT__c = otherCharge.VAT_Rate__c,
                                Due_Amount_Number__c = otherCharge.Amount__c?.setScale(2, RoundingMode.HALF_UP),
                                Description__c = objOtherChargeWrapper.description != '' ? objOtherChargeWrapper.description : otherCharge.Charges_Name__c,
                                Item_Type__c = itemType,
                                Currency__c = inv.Currency__c,
                                Immediate_Registration_fees__c = otherCharge.Immediate_Registration_fees__c
                            );
                            invoiceItemListToInsert.add(invItem);
                        }
                    }                       //Added till here by vikas 23-03 for new invoice structure
    
                    if(!invoiceItemListToInsert.isEmpty()) {
                        system.debug('invoiceItemListToInsert>>'+invoiceItemListToInsert.size());
                        insert invoiceItemListToInsert;
                        Set<Id> invoiceItemIds = new Set<Id>();
    
                        for(Invoice_Item__c item : invoiceItemListToInsert) {
                            if(item.Id != null) {
                                invoiceItemIds.add(item.Id);
                            }
                        }
                        populateTransactionType(invoiceItemIds);
                    }
                    resultRec.responseMsg = 'success';
                    resultRec.recId = invoiceListToInsert[0].Id; // Added by Vikas
                    resultRec.insertedInvoiceIdsSet = invoiceIds;
                    resultRec.IdOrErrorMsg  = 'Invoice created successfully';
                }
    
            }
            else {
                resultRec.responseMsg = 'error';
                resultRec.IdOrErrorMsg  = 'Please check for admin configurations to proceed with invoice creation';
            }
    
        }
        catch(Exception ex) {
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg  = ex.getMessage();
        }
        return resultRec;
    }
    
    public static OtherChargeWrapper getOtherChargeWrapperBasedOnCustIdAndCharge(Customer_Unit_Other_Charges__c oc,Map<String, Map<String, OtherChargeWrapper>> custUnitToChargeTypeMap) {
        OtherChargeWrapper objOtherChargeWrapper;
        if(custUnitToChargeTypeMap.containskey(oc.Customer_Unit__c) && 
           custUnitToChargeTypeMap.get(oc.Customer_Unit__c) != null) {
               Map<String, OtherChargeWrapper> chargeTypeMap = custUnitToChargeTypeMap.get(oc.Customer_Unit__c);  
               if(chargeTypeMap.containskey(oc.Charges_Name__c) && 
                  chargeTypeMap.get(oc.Charges_Name__c) != null) {
                      objOtherChargeWrapper = chargeTypeMap.get(oc.Charges_Name__c);
                  }   
           }
        return objOtherChargeWrapper;
    }
    public class Result {
        @AuraEnabled
        public String responseMsg { get;set; }
        @AuraEnabled
        public String IdOrErrorMsg { get;set; }
        @AuraEnabled
        public string recId { get;set; }
        @AuraEnabled
        public Set<Id> insertedInvoiceIdsSet { get;set; }
        @AuraEnabled
        public string objectApiName { get;set; }
    }
    
    public class OtherChargeWrapper {
        @AuraEnabled
        public Set<Id> otherChargeIds { get;set; }
        @AuraEnabled
        public string customerUnitId { get;set; }
        @AuraEnabled
        public string chargeType { get;set; }
        @AuraEnabled
        public string category { get;set; }
        @AuraEnabled
        public string description { get;set; }
        @AuraEnabled
        public string terminationNoticeId { get;set; }
        @AuraEnabled
        public string caseId { get;set; }
    }
    
    private static Boolean isCase = false;
    // Added by Vikas
    @AuraEnabled
    public static Result invoiceCreationFromPlan(List<String> paymentLineItemIdLst, Boolean isActual, String caseId, String customerUnit) {
        Result resultRec = new Result();
        try{
            if(paymentLineItemIdLst.isEmpty()) {
                return null;
            }
            
            if(!String.isEmpty(caseId)) {
                List<Case> csRecords = [SELECT Id,RecordType.DeveloperName,RecordType.name FROM Case WHERE Id =: caseId];
                if(csRecords.size() > 0 && csRecords[0].RecordType.DeveloperName == 'Assignment') {
                    isCase = true;
                }
            }
            Map<id,id> resultMap = new Map<id,id>();
            resultMap = ProfromaInvoiveCreationFromInstallment(paymentLineItemIdLst, isActual);
            
            if(resultMap!=null && resultMap.size()>0){
                if(resultMap.size() == 1) {
                    String firstKey = resultMap.keySet().iterator().next();
                    resultRec.recId = resultMap.get(firstKey);
                    resultRec.objectApiName = 'Invoice__c';
                }else if(!String.isEmpty(customerUnit)) {
                    List<Customer_Unit__c> cUnits = [SELECT Id,Sales_Booking__c from Customer_Unit__c WHERE Id =: customerUnit];
                    if(cUnits.size() > 0)
                        resultRec.recId = cUnits[0].Sales_Booking__c;
                    resultRec.objectApiName = 'Sales_Booking__c';
                }
                resultRec.responseMsg =  'success';
                resultRec.IdOrErrorMsg = 'Invoice created successfully';
            }else {
                resultRec.responseMsg =  'fail';
                resultRec.IdOrErrorMsg = 'Invoice creation failed';
            }
        } catch(Exception ex) {
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg  = ex.getMessage();
        }
        return resultRec;
    }
    
    @AuraEnabled(cacheable=true)
    public static Customer_Unit__c getLatestCustomerUnit(Id salesBookingId) {
        if (String.isBlank(salesBookingId)) return null;
        List<Customer_Unit__c> cuList = [
            SELECT Id, Sales_Booking__c
            FROM Customer_Unit__c
            WHERE Sales_Booking__c = :salesBookingId
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        
        return (cuList.isEmpty()) ? null : cuList[0];
    }
    
    
    // Added By Akshay - Map to store SubTypes for queueable execution
    public Map<Id, String> pliIdToSubTypeMap;

    public CreateInvoiceController(List<String> downPaymentTermIdList,List<CreateInvoiceController.OtherChargeWrapper> ocWrapperList) {
        this.dpPaymentTermIdList = downPaymentTermIdList;
        this.otherChargeWrapperList = ocWrapperList;
    }

    public CreateInvoiceController(List<String> downPaymentTermIdList,List<CreateInvoiceController.OtherChargeWrapper> ocWrapperList, Map<Id, String> pliIdToSubTypeMap) {
        this.dpPaymentTermIdList = downPaymentTermIdList;
        this.otherChargeWrapperList = ocWrapperList;
        this.pliIdToSubTypeMap = pliIdToSubTypeMap;
    }
    
    public void execute(QueueableContext context) {
        system.debug('dpPaymentTermIdList>>'+dpPaymentTermIdList);
        system.debug('otherChargeWrapperList>>'+otherChargeWrapperList);
        if(dpPaymentTermIdList != null && dpPaymentTermIdList.size() > 0) {
            system.debug('dpPaymentTermIdList>>'+dpPaymentTermIdList);
            CreateInvoiceController.byPassQuery = true;
            ProfromaInvoiveCreationFromInstallment(dpPaymentTermIdList, true, pliIdToSubTypeMap, null);
        }       
        if(otherChargeWrapperList != null && otherChargeWrapperList.size() > 0) {
            system.debug('otherChargeWrapperList>>'+otherChargeWrapperList);
            invoiceCreationForOtherCharges(otherChargeWrapperList);
        }
    }
    
    @AuraEnabled
    public static void createInvoiceForServiceCharge(List<ReceiptChargesWrapper> receiptWarpperList) {
        Map<Id, Decimal> receiptIdVsAmountMap = new Map<Id, Decimal>();
        for (ReceiptChargesWrapper rw : receiptWarpperList) {
            receiptIdVsAmountMap.put(rw.receiptId, rw.amount);
        }
    
        List<Receipt__c> receiptList = [
            SELECT Id,
                   Sales_Booking__c,
                   Currency__c,
                   Customer_Unit__c,
                   Receipt_Amount_Number__c,
                   Unapplied_Amount__c,
                   Service_Charge_Percent__c,
                   Applied_Amount_Number__c,
                   Receipt_Amount_Project_Currency__c
            FROM Receipt__c
            WHERE Id IN :receiptIdVsAmountMap.keySet()
        ];
    
        List<Invoice__c> invoiceListToInsert = new List<Invoice__c>();
        List<Invoice_Item__c> invoiceItemListToInsert = new List<Invoice_Item__c>();
        Map<Id, Receipt__c> mapOfReceipt = new Map<Id, Receipt__c>(receiptList);
        List<Transaction__c> transactionRecords = new List<Transaction__c>();
        List<Receipt__c> receiptRecords = new List<Receipt__c>();
        Map<String, Invoice_VAT_Map__mdt> invVatMap = Invoice_VAT_Map__mdt.getAll();
        Set<String> itemTypeSet = new Set<String>();
    
        for (Receipt__c objReceipt : receiptList) {
            Invoice__c objInv = new Invoice__c(
                Invoice_Type__c = 'Invoice',
                Sales_Booking__c = objReceipt.Sales_Booking__c,
                Currency__c = 'AED',
                Invoice_Description__c = 'Credit Card Charges',
                Customer_Unit__c = objReceipt.Customer_Unit__c,
                Receipt__c = objReceipt.Id,
                validated__c = true,
                Invoice_Category__c = 'Actual',
                Invoice_Due_Date__c = System.today(),
                GL_Date__c = System.today(),
                Billing_Date__c = System.today()
            );
            itemTypeSet.add(objInv.Invoice_Description__c);
            invoiceListToInsert.add(objInv);
        }
    
        Map<String, Invoice_VAT_Map__mdt> itemTypeToVatMap = new Map<String, Invoice_VAT_Map__mdt>();
        for (Invoice_VAT_Map__mdt md : [
            SELECT DeveloperName, Label, Item_Type__c, VAT_Rate__c, VAT_Type__c
            FROM Invoice_VAT_Map__mdt
            WHERE Item_Type__c IN :itemTypeSet
        ]) {
            itemTypeToVatMap.put(md.Item_Type__c, md);
        }
    
        if (!invoiceListToInsert.isEmpty()) {
            insert invoiceListToInsert;
    
            Map<Id, Decimal> receiptIdToInvPaidAmtMap = new Map<Id, Decimal>();
            Set<Receipt__c> receiptsNeedingUnapply = new Set<Receipt__c>();
            Set<Id> customerUnitIdsToApply = new Set<Id>();
    
            for (Invoice__c inv : invoiceListToInsert) {
                Receipt__c objReceipt = mapOfReceipt.get(inv.Receipt__c);
    
                Decimal receiptAmt = receiptIdVsAmountMap.get(objReceipt.Id) != null
                    ? receiptIdVsAmountMap.get(objReceipt.Id)
                    : (objReceipt.Receipt_Amount_Project_Currency__c!= null ? objReceipt.Receipt_Amount_Project_Currency__c: 0);
    
                Decimal vatRate = itemTypeToVatMap.containsKey(inv.Invoice_Description__c)
                    ? itemTypeToVatMap.get(inv.Invoice_Description__c).VAT_Rate__c
                    : 0;
    
                Decimal invItemAmt = getInvoiceDueAmount(receiptAmt, objReceipt.Service_Charge_Percent__c);
                Decimal invItemWithVAT = invItemAmt - getInvoiceDueAmount(invItemAmt, vatRate);
                Decimal invPaidAmtIncVat = invItemWithVAT + ((invItemWithVAT * vatRate) / 100);
    
                receiptIdToInvPaidAmtMap.put(objReceipt.Id, invPaidAmtIncVat);
    
                Decimal unappliedAmt = objReceipt.Unapplied_Amount__c != null ? objReceipt.Unapplied_Amount__c : 0;
                if (unappliedAmt < invPaidAmtIncVat) {
                    receiptsNeedingUnapply.add(objReceipt);
                    
                    if (objReceipt.Customer_Unit__c != null) {
                        customerUnitIdsToApply.add(objReceipt.Customer_Unit__c);
                    }
                }
    
                Invoice_Item__c invItem = new Invoice_Item__c(
                    Invoice__c = inv.Id,
                    Due_Amount_Number__c = invItemWithVAT.setScale(2, RoundingMode.HALF_UP),
                    Description__c = inv.Invoice_Description__c,
                    Item_Type__c = inv.Invoice_Description__c,
                    Paid_Amount__c = invPaidAmtIncVat.setScale(2, RoundingMode.HALF_UP),
                    Currency__c = inv.Currency__c,
                    VAT__c = vatRate
                );
                invoiceItemListToInsert.add(invItem);
            }
    
            if (!receiptsNeedingUnapply.isEmpty()) {
                /*
                 * Assumption:
                 * getPositiveTransactionsForReceipts accepts Set<Id> of Receipt Ids
                 * and unapplyReceiptTransactions accepts the returned value directly.
                 * If your method signatures differ, adjust the types accordingly.
                 */
                List<Transaction__c> positiveTransactionReceiptList = UnapplyTransactions.getPositiveTransactionsForReceipts(new List<Receipt__c>(receiptsNeedingUnapply));
                UnapplyTransactions.unapplyReceiptTransactions(positiveTransactionReceiptList);
    
                receiptList = [
                    SELECT Id,
                           Sales_Booking__c,
                           Currency__c,
                           Customer_Unit__c,
                           Receipt_Amount_Number__c,
                           Unapplied_Amount__c,
                           Service_Charge_Percent__c,
                           Applied_Amount_Number__c
                    FROM Receipt__c
                    WHERE Id IN :receiptIdVsAmountMap.keySet()
                ];
                mapOfReceipt = new Map<Id, Receipt__c>(receiptList);
            }
    
            for (Invoice__c inv : invoiceListToInsert) {
                Receipt__c objReceipt = mapOfReceipt.get(inv.Receipt__c);
                Decimal invPaidAmtIncVat = receiptIdToInvPaidAmtMap.get(objReceipt.Id);
    
                Decimal appliedAmt = objReceipt.Applied_Amount_Number__c != null
                    ? objReceipt.Applied_Amount_Number__c
                    : 0;
    
                receiptRecords.add(new Receipt__c(
                    Id = objReceipt.Id,
                    Applied_Amount_Number__c = appliedAmt + invPaidAmtIncVat,
                    Credit_Card_Service_Charge_Amount__c = invPaidAmtIncVat.setScale(2, RoundingMode.HALF_UP)
                    //Processed_For_Credit_Card__c = true
                ));
            }
    
            if (!invoiceItemListToInsert.isEmpty()) {
                System.debug('invoiceItemListToInsert>>' + invoiceItemListToInsert.size());
                insert invoiceItemListToInsert;
    
                 Set<Id> invoiceItemIds = new Set<Id>();
                for(Invoice_Item__c item : invoiceItemListToInsert) {
                    if(item.Id != null) {
                        invoiceItemIds.add(item.Id);
                    }
                }
                populateTransactionType(invoiceItemIds);
                
                List<Invoice_Item__c> invoiceItemList = [
                    SELECT Id,
                           Invoice__c,
                           Invoice__r.Receipt__c,
                           Invoice__r.Customer_Unit__c,
                           Paid_Amount__c
                    FROM Invoice_Item__c
                    WHERE Id IN :invoiceItemListToInsert
                ];
    
                for (Invoice_Item__c objInv : invoiceItemList) {
                    Transaction__c tc = new Transaction__c();
                    tc.Receipt__c = objInv.Invoice__r.Receipt__c;
                    tc.Invoice_Item__c = objInv.Id;
                    tc.GL_Date__c = System.today();
                    tc.Trnasaction_Date__c = System.today();
                    tc.Type__c = '';
                    tc.Amount_Number__c = objInv.Paid_Amount__c;
                    transactionRecords.add(tc);
                }
    
                if (!transactionRecords.isEmpty()) {
                    insert transactionRecords;
                }
    
                if (!receiptRecords.isEmpty()) {
                    update receiptRecords;
                }
    
                /*if (!customerUnitIdsToApply.isEmpty()) {
                    //for (Id customerUnitId : customerUnitIdsToApply) {
                        Database.executebatch(new ApplyPaymentsBatchViaActiveCustomerUnits(new List<Id>(customerUnitIdsToApply)),1);
                    //}
                }*/
            }
        }
    }
    //New method added by vikas 31/03 to populate Transaction type 
    public static void populateTransactionType(Set<Id> invoiceItemIds) {
        
    List<Invoice_Item__c> invoiceItemList = [
        SELECT Id, Invoice__c, Item_Type__c, Transaction_Type__c 
        FROM Invoice_Item__c
        WHERE Id IN :invoiceItemIds
    ];
    
    Set<Id> invoiceIds = new Set<Id>();
    for (Invoice_Item__c item : invoiceItemList) {
        if(item.Invoice__c != null){
            invoiceIds.add(item.Invoice__c);
        }
    }
    
    Map<Id, Invoice__c> invoiceMap = new Map<Id, Invoice__c>([
        SELECT Id, Customer_Unit__r.Project__c, Transaction_Type__c, Transaction_Type2__c, Invoice_Item_type__c
        FROM Invoice__c 
        WHERE Id IN :invoiceIds
    ]);
    
    Set<Id> projectIds = new Set<Id>();
    for(Invoice__c inv : invoiceMap.values()){
        if(inv.Customer_Unit__r.Project__c != null){
            projectIds.add(inv.Customer_Unit__r.Project__c);
        }
    }
    
    List<Transaction_Type__c> transactionTypeList = [
        SELECT Id, SF_Transaction_Type_Name__c, Transaction_Type_Description__c, Project__c
        FROM Transaction_Type__c
        WHERE Transaction_Category__c = 'Invoice'
        AND Project__c IN :projectIds
    ];
    
    Map<String, Id> txnTypeMap = new Map<String, Id>();
    for(Transaction_Type__c txn : transactionTypeList){
        String key = txn.Project__c + '_' + txn.SF_Transaction_Type_Name__c;
        txnTypeMap.put(key, txn.Id);
    }
    System.debug(txnTypeMap);

    Map<Id, List<Transaction_Type__c>> projectTxnMap = new Map<Id, List<Transaction_Type__c>>();
    for(Transaction_Type__c txn : transactionTypeList){
        if(!projectTxnMap.containsKey(txn.Project__c)){
            projectTxnMap.put(txn.Project__c, new List<Transaction_Type__c>());
        }
        projectTxnMap.get(txn.Project__c).add(txn);
    }

    Map<Id, Integer> invoiceItemCountMap = new Map<Id, Integer>();
    for(AggregateResult ar : [
        SELECT Invoice__c invId, COUNT(Id) cnt
        FROM Invoice_Item__c
        WHERE Invoice__c IN :invoiceIds
        GROUP BY Invoice__c
    ]){
        invoiceItemCountMap.put((Id)ar.get('invId'), (Integer)ar.get('cnt'));
    }

    Set<String> validPicklistValues = new Set<String>();
    for(Schema.PicklistEntry entry : Invoice__c.Invoice_Item_type__c.getDescribe().getPicklistValues()){
        if(entry.isActive()){
            validPicklistValues.add(entry.getValue());
        }
    }
    
    List<Invoice_Item__c> itemsToUpdate = new List<Invoice_Item__c>();

    Map<Id, Map<String, Id>> invoiceItemTypeTxnMap = new Map<Id, Map<String, Id>>();
    
    for(Invoice_Item__c item : invoiceItemList){
        
        if(item.Invoice__c != null && item.Item_Type__c != null){
            
            Invoice__c inv = invoiceMap.get(item.Invoice__c);
            
            if(inv != null && inv.Customer_Unit__r.Project__c != null){

                Integer itemCount = invoiceItemCountMap.get(item.Invoice__c);

                if(itemCount != null && itemCount > 1){

                    // Parking items use the configured Project + SF transaction names.
                    if (inv.Invoice_Item_type__c == 'Car Park Invoice'
                        && (item.Item_Type__c == 'Car Park Invoice Payable' || item.Item_Type__c == 'Car Park Invoice Revenue')) {
                        String transactionName = item.Item_Type__c == 'Car Park Invoice Revenue'
                            ? 'Car Park Invoice' : 'Oqood Invoice';
                        String key = inv.Customer_Unit__r.Project__c + '_' + transactionName;
                        if (txnTypeMap.containsKey(key)) {
                            item.Transaction_Type__c = txnTypeMap.get(key);
                            itemsToUpdate.add(item);
                            if (!invoiceItemTypeTxnMap.containsKey(item.Invoice__c)) {
                                invoiceItemTypeTxnMap.put(item.Invoice__c, new Map<String, Id>());
                            }
                            invoiceItemTypeTxnMap.get(item.Invoice__c).put(item.Item_Type__c, item.Transaction_Type__c);
                        }
                        continue;
                    }

                    List<Transaction_Type__c> txnList = projectTxnMap.get(inv.Customer_Unit__r.Project__c);
                    if(txnList != null){
                        for(Transaction_Type__c txn : txnList){
                            if(txn.Transaction_Type_Description__c != null &&
                               txn.Transaction_Type_Description__c.containsIgnoreCase(item.Item_Type__c)){

                                Boolean isPayableItem = item.Item_Type__c.containsIgnoreCase('Payable');
                                Boolean isRevenueItem = item.Item_Type__c.containsIgnoreCase('Revenue');
                                Boolean isPayableTxn = txn.Transaction_Type_Description__c.containsIgnoreCase('Payable');
                                Boolean isRevenueTxn = txn.Transaction_Type_Description__c.containsIgnoreCase('Revenue');

                                if((isPayableItem && isPayableTxn) || (isRevenueItem && isRevenueTxn)){
                                    item.Transaction_Type__c = txn.Id;
                                    itemsToUpdate.add(item);

                                    if(!invoiceItemTypeTxnMap.containsKey(item.Invoice__c)){
                                        invoiceItemTypeTxnMap.put(item.Invoice__c, new Map<String, Id>());
                                    }
                                    invoiceItemTypeTxnMap.get(item.Invoice__c).put(item.Item_Type__c, txn.Id);
                                    break;
                                }
                            }
                        }
                    }

                } else {

                    String key = inv.Customer_Unit__r.Project__c + '_' + item.Item_Type__c;
                    System.debug(key + ' '+txnTypeMap);
                    if(txnTypeMap.containsKey(key)){
                        item.Transaction_Type__c = txnTypeMap.get(key);
                        itemsToUpdate.add(item);
                    }
                }
            }
        }
    }
    
    if(!itemsToUpdate.isEmpty()){
        update itemsToUpdate;
    }
    
    Map<Id, List<Invoice_Item__c>> invoiceToItemsMap = new Map<Id, List<Invoice_Item__c>>();
    for(Invoice_Item__c item : itemsToUpdate){
        if(!invoiceToItemsMap.containsKey(item.Invoice__c)){
            invoiceToItemsMap.put(item.Invoice__c, new List<Invoice_Item__c>());
        }
        invoiceToItemsMap.get(item.Invoice__c).add(item);
    }

    List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
    
    for(Id invId : invoiceToItemsMap.keySet()){

        Invoice__c inv = invoiceMap.get(invId);
        if(inv == null) continue;

        Integer itemCount = invoiceItemCountMap.get(invId);
        List<Invoice_Item__c> relatedItems = invoiceToItemsMap.get(invId);

        if(itemCount != null && itemCount > 1){

            if(inv.Invoice_Item_type__c == null && validPicklistValues.contains('Admin Fee Invoice')){
                inv.Invoice_Item_type__c = 'Admin Fee Invoice';
            }

            Map<String, Id> itemTypeTxnIds = invoiceItemTypeTxnMap.get(invId);
            if(itemTypeTxnIds != null){
                for(String itemType : itemTypeTxnIds.keySet()){
                    if(itemType.containsIgnoreCase('Payable')){
                        inv.Transaction_Type2__c = itemTypeTxnIds.get(itemType);
                    } else if(itemType.containsIgnoreCase('Revenue')){
                        inv.Transaction_Type__c = itemTypeTxnIds.get(itemType);
                    }
                }
            }

            invoicesToUpdate.add(inv);

        } else {

            if(relatedItems != null && !relatedItems.isEmpty()){
                Invoice_Item__c item = relatedItems[0];
                if(inv.Invoice_Item_type__c == null){
                    inv.Invoice_Item_type__c = item.Item_Type__c;
                }
                inv.Transaction_Type__c = item.Transaction_Type__c;
                invoicesToUpdate.add(inv);
            }
        }
    }
    
    if(!invoicesToUpdate.isEmpty()){
        update invoicesToUpdate;
    }
}
    
    public static Decimal getInvoiceDueAmount(Decimal receiptAmt, Decimal serviceChargePercent) {
        System.debug(receiptAmt + ' '+serviceChargePercent);
        Decimal invoiceDueAmount =  (receiptAmt  - ((receiptAmt*100)/(100+serviceChargePercent))).setScale(2, RoundingMode.HALF_UP);
        return invoiceDueAmount;
    }
    
    public class ReceiptChargesWrapper {
        public Id receiptId;
        public Decimal amount;
        
        public ReceiptChargesWrapper(Id receiptId, Decimal amount) {
            this.receiptId = receiptId;
            this.amount = amount;
        }
    }
}
