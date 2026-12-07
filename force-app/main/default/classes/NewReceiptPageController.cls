public with sharing class NewReceiptPageController {
    public NewReceiptPageController() {
        
    }
    
    @AuraEnabled //K1
    public static Sales_Booking__c getSalesBookingDetail(String salesBookingId) { 
        List<Sales_Booking__c> SBlst = [SELECT Only_UAE_based_Bank_Transfer_Cheque__c FROM Sales_Booking__c WHERE id =: salesBookingId LIMIT 1];
        if(!SBlst.isEmpty()) {
            return SBlst[0];
        } else { return null;
        }
    }   //K1
    
    @AuraEnabled
    public static List<String> getReceiptCategory(){
        String objectName = 'Receipt__c';
        String fieldName ='Receipt_Category__c';
        List<String> options = new List<String>();
        Schema.SObjectType objSobjectType = Schema.getGlobalDescribe().get(objectName) ;
        Schema.DescribeSObjectResult objDescribeSobject = objSobjectType.getDescribe() ;
        Map<String,Schema.SObjectField> fields = objDescribeSobject.fields.getMap() ;
        Schema.DescribeFieldResult fieldResult = fields.get(fieldName).getDescribe();
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
        for(Schema.PicklistEntry pickListVal : ple){
            System.debug(pickListVal.getLabel() +' '+pickListVal.getValue());
            if(pickListVal.getValue() != 'EOI'){
                options.add(pickListVal.getValue());
            }
        }
        return options;
    }
    
    @AuraEnabled
    public static List<Payment_Line_Item__c> getPaymentPlanDetailsByCustomerUnitId(String customerUnitId) {
        List<Payment_Line_Item__c> paymentPlanDetails = new List<Payment_Line_Item__c>();
        system.debug('paymentPlanDetails'+paymentPlanDetails);
        try {
            paymentPlanDetails = [SELECT Id, Name, CreatedDate, Installment__c, Due_Amount_Number__c,
                                  Selected_Payment_Plan__r.Customer_Unit__r.Id,Payment_Date__c,Due_Amount__c,Paid__c 
                                  FROM Payment_Line_Item__c
                                  WHERE Selected_Payment_Plan__r.Customer_Unit__r.Id = :customerUnitId
                                  AND Paid__c != 'Yes' AND Invoice_Generated__c != true AND Balance_to_Pay__c > 0];
            system.debug('paymentPlanDetails--> '+paymentPlanDetails);
        } catch(Exception e) {
            System.debug('Error occurred: ' + e.getMessage());
        }
        return paymentPlanDetails;
    }
    
    // @AuraEnabled
    // public static String createPDCRecords(String customerId, String chequeDataJsonList, Id receiptId) {
    //     System.debug('Received chequeDataJsonList: ' + chequeDataJsonList);
    //     try {
    //         // Deserialize JSON into a generic Object and explicitly cast to a List<Object>
    //         Object deserializedData = JSON.deserializeUntyped(chequeDataJsonList);
    //         if (deserializedData instanceof List<Object>) {
    //             List<Object> dataList = (List<Object>) deserializedData;
    //             List<PDC__c> pdcList = new List<PDC__c>();
    //             for (Object obj : dataList) {
    //                 if (obj instanceof Map<String, Object>) {
    //                     Map<String, Object> chequeData = (Map<String, Object>) obj;
    //                     PDC__c pdc = new PDC__c();
    //                     pdc.Customer_Unit__c = customerId;
    //                     pdc.Cheque__c = (String) chequeData.get('Cheque__c');
    //                     pdc.Customer_Bank_Name__c = (String) chequeData.get('Customer_Bank_Name__c');
    //                     pdc.Cheque_Date__c = Date.valueOf((String) chequeData.get('Cheque_Date__c'));
    //                     pdc.Cheque_Amount__c = Decimal.valueOf(chequeData.get('Receipt_Amount__c') + '');
    //                     pdc.Payment_Line_Item__c = (String) chequeData.get('installmentId');
    //                     pdc.Receipt__c = receiptId; // Assigning receipt ID
    //                     pdcList.add(pdc);
    //                 }
    //             }
    
    //             // Insert all PDC records
    //             if (!pdcList.isEmpty()) {
    //                 insert pdcList;
    //             }
    
    //             return 'Success';
    //         } else {
    //             throw new AuraHandledException('Invalid JSON format');
    //         }
    //     } catch (Exception e) {
    //         System.debug('Error inserting PDC records: ' + e.getMessage());
    //         throw new AuraHandledException('Error creating PDC records: ' + e.getMessage());
    //     }
    // }
    
    //----Start New Receipt Method ----//
    @AuraEnabled
    public static Result getReceiptMethodNew( Boolean isUnIdentified, String modeOfPayment, String customerUnitId, String operatingUnitId) {
        System.debug('modeOfPayment ==>'+ modeOfPayment);
        System.debug('customerUnitId ==>'+ customerUnitId);
        System.debug('isUnIdentified ==>'+ isUnIdentified);
        System.debug('OperatingUnitId ==>'+ OperatingUnitId);
        ID UnitProjectId=null;
        ID UnitBUId=null;
        Customer_Unit__c customerUnitRec;
        
        Result resultRec = new Result();
        resultRec.responseMsg = 'No receipt method found.';
        
        if(!String.isEmpty(customerUnitId)){
            List<Customer_Unit__c> customerUnitRecList = [SELECT Id, Project__c,  Project__r.Operating_Unit__c FROM Customer_Unit__c WHERE Id =:customerUnitId LIMIT 1];
            if(customerUnitRecList!=null && customerUnitRecList.size()>0){
                customerUnitRec = customerUnitRecList[0];
                UnitBUId = customerUnitRec.Project__r.Operating_Unit__c;
                UnitProjectId = customerUnitRec.Project__c;
            }
        }
        
        if(modeOfPayment == 'Cheque') {
            modeOfPayment = 'Check';
        }
        
        List<Receipt_Method__c> receiptMethodList =  new List<Receipt_Method__c> ();
        Set<Receipt_Method__c> receiptMethodSet =  new Set<Receipt_Method__c> ();
        
        if(!String.isEmpty(modeOfPayment)){
            if(!isUnIdentified) {
                System.debug('UnitBUId ==>'+ UnitBUId);
                System.debug('UnitProjectId ==>'+ UnitProjectId);
                if(UnitBUId!=null){
                    List<Receipt_Method__c> RM_Lst1 = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c =:modeOfPayment  AND Project__c=null ];
                    system.debug('RM_Lst1>>'+ RM_Lst1.size());
                    receiptMethodSet.addAll(RM_Lst1);
                }
                
                if(modeOfPayment =='Bank Transfer' && !String.isEmpty(UnitProjectId)){
                    List<Receipt_Method__c> RM_Lst2 = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c =:modeOfPayment AND Business_Unit__c =:UnitBUId AND Project__c=:UnitProjectId  AND  (BankAccount__r.Account_Type__c IN ('Escrow Account','Corporate Account')) ];
                    system.debug('RM_Lst2>>'+ RM_Lst2.size());
                    receiptMethodSet.addAll(RM_Lst2);
                    
                }else if(modeOfPayment =='Credit Card' || modeOfPayment ==' Wire Transfer' || modeOfPayment =='Cash' || modeOfPayment =='E-Portal'){
                    system.debug('Indide E-Portal');
                    //List<Receipt_Method__c> RM_Lst2 = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c =:modeOfPayment AND Business_Unit__c =:UnitBUId ];
                    List<Receipt_Method__c> RM_Lst2 = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c =:modeOfPayment ];
                    system.debug('RM_Lst2>>'+ RM_Lst2.size());
                    receiptMethodSet.addAll(RM_Lst2);
                    
                }else if(!String.isEmpty(UnitProjectId)){
                    List<Receipt_Method__c> RM_Lst2 = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c =:modeOfPayment AND Business_Unit__c =:UnitBUId AND Project__c=:UnitProjectId ];
                    system.debug('RM_Lst2>>'+ RM_Lst2.size());
                    receiptMethodSet.addAll(RM_Lst2);
                    
                }
                
                receiptMethodList = new List<Receipt_Method__c>(receiptMethodSet);
                system.debug('receiptMethodList>>'+ receiptMethodList.size());
                
                resultRec.responseMsg = 'success';
                resultRec.receiptMethods = receiptMethodList;
            }
            else {
                
                if(modeOfPayment =='Bank Transfer' && !String.isEmpty(operatingUnitId)){
                    List<Receipt_Method__c> RM_Lst3 = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c =:modeOfPayment  AND  (BankAccount__r.Account_Type__c IN ('Escrow Account','Corporate Account'))];
                    system.debug('2 RM_Lst3>>'+ RM_Lst3.size());
                    receiptMethodList.addAll(RM_Lst3);
                    
                }else if(!String.isEmpty(operatingUnitId)){
                    List<Receipt_Method__c> RM_Lst3 = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c =:modeOfPayment  ];
                    system.debug('2 RM_Lst3>>'+ RM_Lst3.size());
                    receiptMethodList.addAll(RM_Lst3);
                    
                }
                
                resultRec.responseMsg = 'success';
                resultRec.receiptMethods = receiptMethodList;
                system.debug('2 receiptMethodList>>'+ receiptMethodList.size());
            }
        }
        else{
            resultRec.responseMsg = 'Mode Of Payment not selected';
        }
        System.debug('resultRec.receiptMethods ==>'+ JSON.serialize(resultRec.receiptMethods));
        return resultRec;
    }
    
    //----End New Receipt Method ----//
    
    //NewReceiptPageController.getReceiptMethod('a0CD7000009QWWIMA4');
    @AuraEnabled(cacheable= true)
    public static Result getReceiptMethod(String salesbookingId){
        Result resultRec = new Result();
        if(!String.isEmpty(salesbookingId)){
            List<Sales_Booking__c> bookingList= [SELECT Id,Project__c,Project__r.Project_Code__c from Sales_Booking__c where id =:salesbookingId];
            if(bookingList != NULL && bookingList.size() > 0){
                system.debug('bookingList[0].Project__c>>'+bookingList[0].Project__c);
                Map<Id,Receipt_Method__c>  receiptMethodList = new Map<Id,Receipt_Method__c>([SELECT Id, name, Receipt_Method_ID__c,Project__c,Project__r.Name,   ProjectCodeOracleID__c, BankAccount__c,BankAccountNumber__c From Receipt_Method__c where Project__c =:bookingList[0].Project__c]);
                system.debug('receiptMethodList >> '+ receiptMethodList);
                if(receiptMethodList != NULL && receiptMethodList.size() > 0){
                    resultRec.responseMsg = 'success';
                    resultRec.receiptMethods = receiptMethodList.values();
                } else {
                    resultRec.responseMsg = 'no receipt method found.';
                }
            }
        }else{
            Map<Id,Receipt_Method__c>  receiptMethodList = new Map<Id,Receipt_Method__c>([SELECT Id, name, Receipt_Method_ID__c,Project__c,Project__r.Name,   ProjectCodeOracleID__c, BankAccount__c,BankAccountNumber__c From Receipt_Method__c]);
            system.debug('receiptMethodList >> '+ receiptMethodList);
            if(receiptMethodList != NULL && receiptMethodList.size() > 0){
                resultRec.responseMsg = 'success';
                resultRec.receiptMethods = receiptMethodList.values();
            } else {
                resultRec.responseMsg = 'no receipt method found.';
            }
        }
        
        system.debug('resultRec >> '+ resultRec);
        return resultRec;
    }
    
    @AuraEnabled(cacheable= true)
    public static Result getReceiptMethodByUnitId(String customerUnitId){
        System.debug('Check customer unit Id '+customerUnitId);
        Result resultRec = new Result();
        if(!String.isEmpty(customerUnitId)){
            List<Customer_Unit__c> CustUnitList= [SELECT Id,Project__c,Project__r.Project_Code__c from Customer_Unit__c where id =:customerUnitId];
            if(CustUnitList != NULL && CustUnitList.size() > 0){
                system.debug('bookingList[0].Project__c>>'+CustUnitList[0].Project__c);
                Map<Id,Receipt_Method__c>  receiptMethodList = new Map<Id,Receipt_Method__c>([SELECT Id, name, Receipt_Method_ID__c,Project__c,Project__r.Name,   ProjectCodeOracleID__c, BankAccount__c,BankAccountNumber__c From Receipt_Method__c where Project__c =:CustUnitList[0].Project__c]);
                system.debug('receiptMethodList >> '+ receiptMethodList);
                if(receiptMethodList != NULL && receiptMethodList.size() > 0){
                    resultRec.responseMsg = 'success';
                    resultRec.receiptMethods = receiptMethodList.values();
                } else {
                    resultRec.responseMsg = 'no receipt method found.';
                }
            }
        }
        
        system.debug('resultRec >> '+ resultRec);
        return resultRec;
    }
    
    // @AuraEnabled(cacheable= true)
    // public static Result getReceiptMethod(String operatingUnit){
    //     Result resultRec = new Result();
    //     Map<Id,Receipt_Method__c> receiptMethodList = new Map<Id,Receipt_Method__c>();
    //     if(String.isNotBlank(operatingUnit)){
    //         receiptMethodList = new Map<Id,Receipt_Method__c>([SELECT Id, Name__c, Receipt_Method_ID__c, Operating_Unit__c From Receipt_Method__c where Operating_Unit__c =: operatingUnit]);
    //     }/*else{
    //         receiptMethodList = new Map<Id,Receipt_Method__c>([SELECT Id, Name__c, Receipt_Method_ID__c From Receipt_Method__c]);
    //     }*/
    //     system.debug('receiptMethodList ::::: '+ receiptMethodList);
    //     if(receiptMethodList != NULL && receiptMethodList.size() > 0){
    //         resultRec.responseMsg = 'success';
    //         resultRec.receiptMethods = receiptMethodList.values();
    //     } else {
    //         resultRec.responseMsg = 'no receipt method found.';
    //     }
    //     system.debug('resultRec ::::: '+ resultRec);
    //     return resultRec;
    // }
    
    //Added by Ghouse
    @AuraEnabled(cacheable=true)
    public static Result getReceiptMethodForOperatingUnit(String operatingUnitId, String modeOfPayment){
        Result resultRec = new Result();
        Map<Id,Receipt_Method__c> receiptMethodList = new Map<Id,Receipt_Method__c>();
        Set<Id> projectIds = new Set<Id>();
        if (String.isNotBlank(operatingUnitId)){
            try{
                List<Project__c> projectList = [
                    SELECT Id
                    FROM Project__c
                    WHERE Operating_Unit__c = :operatingUnitId
                ];
                system.debug('projectList--> '+projectList);
                if (!projectList.isEmpty()){
                    
                    for(Project__c proj : projectList){
                        projectIds.add(proj.Id);
                    }
                    receiptMethodList = new Map<Id,Receipt_Method__c>([SELECT Id, Name, Receipt_Method_ID__c,Project__c,Project__r.Name, Operating_Unit__c From Receipt_Method__c where (Project__c  IN :projectIds OR Operation_Unit_Name__c =:operatingUnitId) AND Mode_Of_Payment__c =: modeOfPayment]);
                    system.debug('receiptMethodList --> '+ receiptMethodList);
                }else{
                    receiptMethodList = new Map<Id,Receipt_Method__c>([SELECT Id, Name, Receipt_Method_ID__c From Receipt_Method__c]);
                }
                if (!receiptMethodList.isEmpty()){
                    resultRec.responseMsg = 'success';
                    resultRec.receiptMethods = receiptMethodList.values();
                } else{resultRec.responseMsg = 'No receipt methods found for the given operating unit.';
                }
            }catch(Exception e){ resultRec.responseMsg = 'Error occurred: ' + e.getMessage();
            }
        } else{ resultRec.responseMsg = 'Operating Unit ID is required.';
        }
        System.debug('Result Response: ' + resultRec);
        return resultRec;
    }
    
    @AuraEnabled(cacheable=true)
    public static Result getReceiptMethodByCustomerUnit(String customerUnitId) {
        Result resultRec = new Result();
        Map<Id,Receipt_Method__c> receiptMethodList = new Map<Id,Receipt_Method__c>();
        if (String.isNotBlank(customerUnitId)) {
            try {
                Customer_Unit__c customerUnit = [SELECT Id, Project__c FROM Customer_Unit__c WHERE Id = :customerUnitId LIMIT 1];
                if (customerUnit.Project__c != null) {
                    receiptMethodList = new Map<Id,Receipt_Method__c>([SELECT Id, Name, Receipt_Method_ID__c,Project__c,Project__r.Name, Operating_Unit__c From Receipt_Method__c Where Project__c = :customerUnit.Project__c]);
                }
                if (!receiptMethodList.isEmpty()){
                    resultRec.responseMsg = 'success';
                    resultRec.receiptMethods = receiptMethodList.values();
                } else {
                    resultRec.responseMsg = 'No receipt methods found for the given customer unit.';
                }
            } catch (Exception e) {
                resultRec.responseMsg = 'Error occurred: ' + e.getMessage();
            }
        } else {
            resultRec.responseMsg = 'Customer Unit ID is required.';
        }
        System.debug('Result Response: ' + resultRec);
        return resultRec;
    }
    // Code End by Ghouse
    
    @AuraEnabled(cacheable= true)
    public static Result getBankMaster(String projectId,String modeOfPayment,String opValue){
        Result resultRec = new Result();
        System.debug('modeOfPayment: '+modeOfPayment);
        Map<Id,Bank_Master__c> bankMasterList = new Map<Id,Bank_Master__c>();
        List<Receipt_Method__c> receiptMethodList = new List<Receipt_Method__c>();
        List<Bank_Master__C> bankMasterListFinal = new List<Bank_Master__c>();
        
        if(String.isNotBlank(projectId)){
            bankMasterList = new Map<Id,Bank_Master__c>([SELECT Id, Name,Account_Type__c,Account__c From Bank_Master__c where Project__c =: projectId]);
            //receiptMethodList = [Select id,mode_of_payment__c,Bank_Master__c from Receipt_Method__c where bank_master__c IN:bankMasterList.keyset()];
        }
        else if(String.isNotBlank(opValue))
        {
            Set<ID> bankMasterIDs = new Set<Id>();
            // receiptMethodList = [Select id,mode_of_payment__c,Bank_Master__c from Receipt_Method__c where Operating_Unit__c =:opValue];
            // for(Receipt_Method__c rm:receiptMethodList){
            //     bankMasterIDs.add(rm.Bank_Master__c);
            // }
            // bankMasterList = new Map<Id,Bank_Master__c>([SELECT Id, Name,Account_Type__c,Account__c From Bank_Master__c where ID IN:bankMasterIDs]);
        }
        system.debug('bankMasterList ::::: '+ bankMasterList);
        if(bankMasterList != NULL && bankMasterList.size() > 0){
            resultRec.responseMsg = 'success';
            //for(Receipt_Method__c rm:receiptMethodList){
            //if(rm.Mode_of_Payment__c.contains(modeOfPayment)){
            //     bankMasterListFinal.add(bankMasterList.get(rm.Bank_Master__c));
            // }
            //}
            // if(bankMasterListFinal.size() > 0){
            //     resultRec.bankmasterRecords = bankMasterListFinal;
            // }
            // else
            // {
            //     resultRec.responseMsg = 'no bank master found.';
            // }
        } else {
            resultRec.responseMsg = 'no bank master found.';
        }
        system.debug('resultRec ::::: '+ resultRec);
        return resultRec;
    }
    
    @AuraEnabled(cacheable= true)
    public static Result getCustomerUnitDetails(String salesBookingId){
        system.debug('salesBookingId ::::: '+ salesBookingId);
        Map<Id,Customer_Unit__c> associatedCustomerUnitList = new Map<Id,Customer_Unit__c>();
        Result resultRec = new Result();
        if(String.isNotBlank(salesBookingId)){
            associatedCustomerUnitList = new Map<Id,Customer_Unit__c>([SELECT Id, Name, Sales_Booking__c,Sales_Booking__r.Name,Sales_Booking__r.Token_Amount__c,Sales_Booking__r.Mode_of_Payment__c, Project__r.Project_Currency__c,Token_Amount_Number__c,Sales_Booking__r.Deal_Submission_Date__c From Customer_Unit__c WHERE Sales_Booking__c =: salesBookingId AND Unit_Active__c = 'Yes']);
        } else {
            associatedCustomerUnitList = new Map<Id,Customer_Unit__c>([SELECT Id, Name, Sales_Booking__c,Sales_Booking__r.Name,Sales_Booking__r.Token_Amount__c,Sales_Booking__r.Mode_of_Payment__c, Project__r.Project_Currency__c,Token_Amount_Number__c,Sales_Booking__r.Deal_Submission_Date__c From Customer_Unit__c WHERE Unit_Active__c = 'Yes' order by name asc]);
        }
        system.debug('associatedCustomerUnitList ::::: '+ associatedCustomerUnitList);
        if(associatedCustomerUnitList != NULL && associatedCustomerUnitList.size() > 0){
            resultRec.responseMsg = 'success';
            resultRec.unitRecordList = associatedCustomerUnitList.values();
        } else { resultRec.responseMsg = 'no active customer units are associated.';
        }
        system.debug('resultRec ::::: '+ resultRec);
        return resultRec;
    }
    
    @AuraEnabled
    public static Result getCustomerUnitById(String cusId){
        Result resultRec = new Result();
        Map<Id,Customer_Unit__c> associatedCustomerUnitList = new Map<Id,Customer_Unit__c>();
        if(String.isNotBlank(cusId)){
            associatedCustomerUnitList = new Map<Id,Customer_Unit__c>([SELECT Id, Name, Sales_Booking__c,Project__c, Project__r.Operating_Unit__c  From Customer_Unit__c WHERE Id =: cusId]);
        }
        if(associatedCustomerUnitList != NULL && associatedCustomerUnitList.size() > 0){
            resultRec.responseMsg = 'success';
            resultRec.unitRecordList = associatedCustomerUnitList.values();
        } else {
            resultRec.responseMsg = 'no customer units are found.';
        }
        return resultRec;
    }
    
   /* @AuraEnabled(cacheable=true)
    public static Customer_Unit__c getCustomerUnit(Id cuId) {
        return [
            SELECT Id, Block_Financial_Transactions__c
            FROM Customer_Unit__c
            WHERE Id = :cuId
        ];
    }*/
    
    
    @AuraEnabled(cacheable= true)
    public static Result getSalesBookingDetails(String customerUnitId){
        system.debug('customerUnitId ::::: '+ customerUnitId);
        Result resultRec = new Result();
        if(customerUnitId != NULL){
            List<Customer_Unit__c> customerUnitRecord = new List<Customer_Unit__c>([SELECT Id, Name, Sales_Booking__c FROM Customer_Unit__c WHERE Id =: customerUnitId]);
            
            system.debug('customerUnitRecord ::::: '+ customerUnitRecord);
            if(customerUnitRecord != NULL && customerUnitRecord.size() > 0){
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = customerUnitRecord[0].Sales_Booking__c;
            } else {
                resultRec.responseMsg = 'no sales booking is associated.';
            }
            system.debug('resultRec ::::: '+ resultRec);
        }
        return resultRec;
    }
    
    @AuraEnabled
    public static Result createReceipt(String newReceiptString, String selectedCustomerUnit, String selectedReceiptMethodName, String selectedReceiptMethodId,
                                       String selectedPaymentPurposeName,String selectedremittanceBankAccountNumber,String bankMasterId, String jsonData,
                                       Boolean bulkCreation, Id caseId, String authCode){
                                           system.debug(' inside createReceipt selectedPaymentPurposeName :: '+selectedPaymentPurposeName);
                                           system.debug(' inside createReceipt selectedReceiptMethodId :: '+selectedReceiptMethodId);
                                           Result resultRec = new Result();
                                           List<Receipt_Method__c> receiptMethodList = new List<Receipt_Method__c>();
                                           List<Receipt__c> receiptsToInsert = new List<Receipt__c>();
                                           
                                           if(selectedReceiptMethodId.startswith('a0a')){
                                               receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE  id =:selectedReceiptMethodId];
                                           }else {
                                               receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE  Receipt_Method_ID__c =:selectedReceiptMethodId];
                                           }
                                           
                                           try {
                                               List<Customer_Unit__c> customerUnitRecord = new List<Customer_Unit__c>();
                                               if(!string.isBlank(selectedCustomerUnit)){
                                                   customerUnitRecord = [SELECT Id, Name, Sales_Booking__c,Project__r.Operating_Unit__c,Sales_Booking__r.Project__r.Operating_Unit__c FROM Customer_Unit__c WHERE Id =: selectedCustomerUnit];
                                               }
                                               Receipt__c newReceiptRecord = (Receipt__c) JSON.deserialize(newReceiptString, Receipt__c.class);
                                               newReceiptRecord.Customer_Unit__c = string.isBlank(selectedCustomerUnit) ?  null : selectedCustomerUnit;
                                               if(customerUnitRecord!=null && customerUnitRecord.size()>0)
                                                   newReceiptRecord.Sales_Booking__c = customerUnitRecord[0].Sales_Booking__c;
                                               newReceiptRecord.Purpose_of_Payment__c = selectedPaymentPurposeName;
                                               if(receiptMethodList!=null && receiptMethodList.size() >0){
                                                   newReceiptRecord.Receipt_Method__c = receiptMethodList[0].Id; // Lookup field Added by Vikas 12 Feb
                                                   newReceiptRecord.Receipt_Method_Name__c = receiptMethodList[0].Name;//selectedReceiptMethodName;
                                                   newReceiptRecord.Receipt_Method_Id__c = receiptMethodList[0].Receipt_Method_ID__c;//selectedReceiptMethodId;
                                               }
                                               //newReceiptRecord.Remittance_Bank_Account_Number__c = selectedremittanceBankAccountNumber;
                                               /*if(bankMasterId != null){
List<Receipt_Method__c> receiptMethodList = [Select id,name__c,Remittance_Bank_Account_Number__c,Mode_of_Payment__c from Receipt_Method__c where Mode_of_Payment__c != null and Bank_Master__c =: bankMasterId limit 1];
if(receiptMethodList.size() > 0){
for(Receipt_Method__c rm:receiptMethodList){
List<String> paymentModes = rm.Mode_Of_Payment__c.Split(';');
if(paymentModes.size() > 0 && paymentModes.contains(newReceiptRecord.Mode_of_Payment__c)){
newReceiptRecord.Receipt_Method_Name__c = receiptMethodList[0].Name__c;
newReceiptRecord.Receipt_Method_Id__c = receiptMethodList[0].id;
newReceiptRecord.Remittance_Bank_Account_Number__c = receiptMethodList[0].Remittance_Bank_Account_Number__c;
newReceiptRecord.Bank_Master__c = bankMasterId;
break;
}
}
}
}*/
                                               
                                               //Added by Ravi to check  duplicate Auth Code withing the same operating unit
                                               String Operating_Unit='';
                                               
                                               String eoiId = newReceiptRecord?.EOI__c != null ? newReceiptRecord?.EOI__c : null;
                                               String leadId = newReceiptRecord?.Lead__c != null ? newReceiptRecord?.Lead__c : null;
                                               if(!string.isBlank(selectedCustomerUnit)){
                                                   newReceiptRecord.Operating_Unit__c = customerUnitRecord[0].Project__r?.Operating_Unit__c !=null ? customerUnitRecord[0].Project__r.Operating_Unit__c : customerUnitRecord[0].Sales_Booking__r.Project__r.Operating_Unit__c;
                                                   Operating_Unit = customerUnitRecord[0].Project__r.Operating_Unit__c;
                                               }
                                               if(eoiId != '' && Operating_Unit != ''){
                                                   system.debug('eoiId: '+eoiId);
                                                   List<EOI__c> eoiRecord = [SELECT Id, Project__r.Operating_Unit__c FROM EOI__c WHERE Id =: eoiId];
                                                   system.debug('eoiRecord: '+eoiRecord.isEmpty());
                                                   Operating_Unit = !eoiRecord.isEmpty() ? eoiRecord[0].Project__r.Operating_Unit__c : null;
                                               }
                                               if(leadId != '' && Operating_Unit != ''){
                                                   List<Lead> leadRecord = [SELECT Id, Interested_Project__r.Operating_Unit__c FROM Lead WHERE Id =: leadId];
                                                   Operating_Unit = !leadRecord.isEmpty() ? leadRecord[0].Interested_Project__r.Operating_Unit__c : null;
                                               }
                                               List<Receipt__c> duplicateAuthCode = new List<Receipt__c>();
                                               if(authCode != null && authCode != '' && string.isNotBlank(authCode)){
                                                   duplicateAuthCode = [SELECT Id, Authorization_Code__c  FROM Receipt__c WHERE Authorization_Code__c =: authCode AND 
                                                                        (Sales_Booking__r.Project__r.Operating_Unit__c =: Operating_Unit OR
                                                                         Project__r.Operating_Unit__c =: Operating_Unit OR EOI__r.Project__r.Operating_Unit__c =: Operating_Unit OR
                                                                         Lead__r.Interested_Project__r.Operating_Unit__c =: Operating_Unit)];
                                               }
                                               if(duplicateAuthCode.size() > 0){
                                                   resultRec.responseMsg = 'Duplicate Authorization found, please enter a different code';
                                                   return resultRec;
                                               }
                                               //till here
                                               if( newReceiptRecord.Currency__c == 'AED') {
                                                    newReceiptRecord.Exchange_Rate_Date__c = Date.today();
                                                    if(String.isBlank(String.valueOF(newReceiptRecord.Exchange_Rate__c)) ){
                                                        newReceiptRecord.Exchange_Rate__c=1;
                                                    }
                                               }
                                               if(bulkCreation){
                                                   Object deserializedData = JSON.deserializeUntyped(jsonData);
                                                   if (deserializedData instanceof List<Object>) {
                                                       List<Object> dataList = (List<Object>) deserializedData;
                                                       List<PDC__c> pdcList = new List<PDC__c>();
                                                       for (Object obj : dataList) {
                                                           system.debug('before ==>'+obj);
                                                           if (obj instanceof Map<String, Object>) {
                                                               Map<String, Object> receiptData = (Map<String, Object>) obj;
                                                               system.debug(receiptData);
                                                               Receipt__c receipt = new Receipt__c();
                                                               receipt.Receipt_Date__c = newReceiptRecord.Receipt_Date__c;
                                                               receipt.Cheque_Type__c = newReceiptRecord.Cheque_Type__c;
                                                               receipt.GL_Date__c = newReceiptRecord.GL_Date__c;
                                                               receipt.Exchange_Rate_Date__c = newReceiptRecord.Exchange_Rate_Date__c;
                                                               receipt.Purpose_of_Payment__c = newReceiptRecord.Purpose_of_Payment__c;
                                                               receipt.Operating_Unit__c = newReceiptRecord.Operating_Unit__c;
                                                               receipt.Receipt_Method__c = receiptMethodList[0].Id;
                                                               receipt.Receipt_Method_ID__c = newReceiptRecord.Receipt_Method_ID__c;
                                                               receipt.Currency__c = newReceiptRecord.Currency__c;
                                                               receipt.Exchange_Rate__c = newReceiptRecord.Exchange_Rate__c;
                                                               receipt.Receipt_Method_Name__c = newReceiptRecord.Receipt_Method_Name__c;
                                                               receipt.Unidentified__c = newReceiptRecord.Unidentified__c;
                                                               receipt.Receipt_Mode__c = newReceiptRecord.Receipt_Mode__c;
                                                               receipt.Receipt_Category__c = newReceiptRecord.Receipt_Category__c;
                                                               receipt.Customer_Unit__c = newReceiptRecord.Customer_Unit__c;
                                                               receipt.Sales_Booking__c = newReceiptRecord.Sales_Booking__c;
                                                               receipt.Payment_Term__c = (String) receiptData.get('installmentId');
                                                               receipt.Mode_of_Payment__c = (String) receiptData.get('Mode_of_Payment__c');
                                                               receipt.Cheque__c = (String) receiptData.get('Cheque__c');
                                                               receipt.Customer_Bank_Name__c = (String) receiptData.get('Customer_Bank_Name__c');
                                                               receipt.Cheque_Date__c = Date.valueOf((String) receiptData.get('Cheque_Date__c'));
                                                               receipt.Receipt_Amount_Number__c = (Decimal) receiptData.get('Receipt_Amount__c');
                                                               if(leadId != ''){
                                                                   receipt.Lead__c = leadId;
                                                               }
                                                               if(eoiId != ''){
                                                                   receipt.EOI__c = eoiId;
                                                               }
                                                               // Add the new record to the list
                                                               receiptsToInsert.add(receipt);
                                                           }
                                                       }
                                                   }
                                               }
                                               else {
                                                   receiptsToInsert.add(newReceiptRecord);
                                               }
                                               if (!receiptsToInsert.isEmpty()) {
                                                   system.debug('receiptsToInsert ==>'+receiptsToInsert);
                                                   insert receiptsToInsert;
                                                   if(caseId != null)  update new Case(Id = caseId, Receipt__c = receiptsToInsert[0].Id);
                                               }
                                               system.debug('newReceiptRecord ::::: '+receiptsToInsert);
                                               system.debug(' receiptsToInsert[0]==>'+ String.valueOf(receiptsToInsert[0].Id));
                                               resultRec.responseMsg = 'success';
                                               resultRec.IdOrErrorMsg = receiptsToInsert.size() == 1 ? String.valueOf(receiptsToInsert[0].Id) : '';
                                               resultRec.navToRec = receiptsToInsert.size() == 1 ? 'true' : 'false';
                                           } catch(exception e){
                                               resultRec.responseMsg = 'error';
                                               String err='';
                                               if(e.getMessage().indexOf(':')< e.getMessage().lastIndexOf(':'))
                                                   err = e.getMessage().substring(e.getMessage().indexOf(':'), e.getMessage().lastIndexOf(':'));
                                               else
                                                   err = e.getMessage();
                                               system.debug('err>>'+err);
                                               if(err.containsIgnoreCase('DUPLICATE_VALUE') && err.containsIgnoreCase('Receipt_Authorization_Unique__c')) {
                                                   String receiptId = err.substringAfterLast('id:').trim();
                                                   List<Receipt__c> receiptList = [Select Id,Name From Receipt__c Where Id=:receiptId Limit 1];
                                                   if(receiptList != null && receiptList.size() > 0) {
                                                       err = 'A record with this authorization code already exists: '+receiptList[0].Name;
                                                   }
                                                   
                                               }
                                               system.debug('err>>'+err);
                                               resultRec.IdOrErrorMsg = err;//e.getMessage();
                                               return resultRec;
                                           }
                                           return resultRec;
                                       }
    
    //Added by:Manushree 30/07/2024 - Post Go Live Request
    @AuraEnabled(cacheable= true)
    public static Result getPaymentPurpose(String customerUnitId){
        
        system.debug('customerUnit ::: '+customerUnitId);
        List<Selected_Payment_Plan__c> unitPaymentPlan;
        List<Payment_Line_Item__c> paymentTerms;
        Result resultRec = new Result();
        resultRec.paymentLineItems = new List<Payment_Line_Item__c>();
        
        if(String.isNotBlank(customerUnitId)){
            unitPaymentPlan =[Select id,(Select Id,Installment__c from Payment_Line_Items__r ORDER BY Installment__c) from Selected_Payment_Plan__c where Is_Active__c = true and Customer_Unit__c =:customerUnitId];
            paymentTerms = (unitPaymentPlan != null && unitPaymentPlan.size() > 0) ? unitPaymentPlan[0].Payment_Line_Items__r : null;
        }
        if(paymentTerms != null && paymentTerms.size() > 0){
            resultRec.responseMsg = 'success';
            for(Payment_Line_Item__c paymentTerm :paymentTerms){
                if(paymentTerm.Installment__c != null){
                    resultRec.paymentLineItems.add(paymentTerm);
                }
            }
        } else {
            resultRec.responseMsg = 'no payment terms found.';
        }
        system.debug('resultRec ::::: '+ resultRec);
        return resultRec;
    }
    
    @AuraEnabled
    public static List<Receipt_Method__c> getReceiptMethodName(String modeOfPayment, String customerUnit, Boolean isIdentified, String projectId) {
        System.debug('modeOfPayment ==>'+ modeOfPayment);
        System.debug('customerUnit ==>'+ customerUnit);
        System.debug('isIdentified ==>'+ isIdentified);
        System.debug('projectId ==>'+ projectId);
        List<Receipt_Method__c> receiptMethodList =  new List<Receipt_Method__c> ();
        if(modeOfPayment == 'Cheque') {
            modeOfPayment = 'Check';
        }
        if(isIdentified && customerUnit != '' && customerUnit != null) {
            Customer_Unit__c customerUnitRec = [SELECT Id, Project__c FROM Customer_Unit__c WHERE Id =:customerUnit LIMIT 1];
            if(modeOfPayment == 'Cash') {
                receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Project__c =:customerUnitRec.Project__c AND Mode_Of_Payment__c = 'Cash'];
            } else {
                receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Project__c =:customerUnitRec.Project__c AND (BankAccount__r.Account_Type__c IN ('Escrow Account','Corporate Account') AND Mode_Of_Payment__c =:modeOfPayment AND Mode_Of_Payment__c != 'Cash')];
            }
        } else {
            if(modeOfPayment == 'Cash') {
                receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE (Project__c =:projectId OR Project__c = null) AND Mode_Of_Payment__c = 'Cash'];
            } else {
                receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE (Project__c =:projectId OR Project__c = null) AND (BankAccount__r.Account_Type__c IN ('Escrow Account','Corporate Account') AND Mode_Of_Payment__c =:modeOfPayment AND Mode_Of_Payment__c != 'Cash')];
            }
        }
        System.debug('receiptMethodList ==>'+ JSON.serialize(receiptMethodList));
        return receiptMethodList;
    }
    
    @AuraEnabled
    public static List<Receipt_Method__c> getReceiptMethodName2(String modeOfPayment, String customerUnit, String operatingUnit, Boolean isIdentified, String projectId) {
        System.debug('modeOfPayment ==>'+ modeOfPayment);
        System.debug('customerUnit ==>'+ customerUnit);
        System.debug('isIdentified ==>'+ isIdentified);
        System.debug('projectId ==>'+ projectId);
        System.debug('operatingUnit ==>'+ operatingUnit);
        List<Receipt_Method__c> receiptMethodList =  new List<Receipt_Method__c> ();
        if(modeOfPayment == 'Cheque') {
            modeOfPayment = 'Check';
        }
        
        if(operatingUnit != '' && operatingUnit != null) {
            Result resultRec = getReceiptMethodForOperatingUnit(operatingUnit, modeOfPayment);
            System.debug('getReceiptMethodName2 resultRec ==>'+ resultRec);
            return resultRec.receiptMethods;
        }else if(isIdentified && customerUnit != '' && customerUnit != null) {
            Customer_Unit__c customerUnitRec = [SELECT Id, Project__c FROM Customer_Unit__c WHERE Id =:customerUnit LIMIT 1];
            if(modeOfPayment == 'Cash') {
                receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Project__c =:customerUnitRec.Project__c AND Mode_Of_Payment__c = 'Cash'];
            } else {
                receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Project__c =:customerUnitRec.Project__c AND (BankAccount__r.Account_Type__c IN ('Escrow Account','Corporate Account') AND Mode_Of_Payment__c =:modeOfPayment AND Mode_Of_Payment__c != 'Cash')];
            }
        } else {
            if(modeOfPayment == 'Cash') {
                receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE (Project__c =:projectId OR Project__c = null) AND Mode_Of_Payment__c = 'Cash'];
            } else {
                receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE (Project__c =:projectId OR Project__c = null) AND (BankAccount__r.Account_Type__c IN ('Escrow Account','Corporate Account') AND Mode_Of_Payment__c =:modeOfPayment AND Mode_Of_Payment__c != 'Cash')];
            }
        }
        System.debug('receiptMethodList ==>'+ JSON.serialize(receiptMethodList));
        return receiptMethodList;
    }
    
    @AuraEnabled
    public static Buyer__c getPrimaryBuyerNameByUnitId(String cusId)
    {
        if(cusId != null){
            List<Customer_unit__c> customerUnitList = [Select id,Sales_Booking__c from Customer_unit__c where id =:cusId limit 1];
            if(customerUnitList.size() > 0){
                List<Buyer__c> buyerList = [Select id,Name,Account__c,Sales_Booking__c, Sales_Booking__r.Only_UAE_based_Bank_Transfer_Cheque__c  from Buyer__C where Sales_Booking__c =:customerUnitList[0].Sales_Booking__c and Primary_Party__c = true limit 1];
                if(buyerList.size() >0 )
                    return buyerList[0];
                else
                    return null;
            }
            else
                return null;
        }
        return null;
    }
    
    @AuraEnabled
    public static Boolean ValidateGLDate(String glDate){
        
        system.debug('glDate >>> '+glDate);
        List<String> lst = glDate.split('-');
        system.debug('lst >>> '+lst);
        String monthName =Utility.getMonthName(Integer.valueOF(lst[1]));
        system.debug('monthName >>> '+monthName+'-'+lst[0].subString(2,4));
        
        Date myDate = Date.newInstance(Integer.valueOF(lst[0]), Integer.valueOF(lst[1]), Integer.valueOF(lst[0].subString(0,2)));
        
        system.debug('myDate >>> '+myDate);
        
        List<GL_Period_Master__c> glLst= [select id,Module__c,Status__c,PeriodStartDate__c,PeriodEndDate__c from GL_Period_Master__c where Status__c='Open' AND Module__c='GL' AND PeriodStartDate__c<=:myDate AND PeriodEndDate__c >= :myDate];
        system.debug('glLst >>'+glLst);
        if(glLst!=null && glLst.size()>0){
            return true;
        }
        return false;
    }
    @AuraEnabled(cacheable=true)

    public static Customer_Unit__c getCustomerUnit(Id cuId) {
    return [
    SELECT Id, Block_Financial_Transactions__c, Unit_Active__c,Sales_Booking__r.Deal_Submission_Date__c
    FROM Customer_Unit__c
    WHERE Id = :cuId
    ];

    }
    
    @AuraEnabled
    public static Map<String, Object> getInitValuesFomCase(Id caseId){
        
        Map<String, Object> result = new Map<String, Object>();
        try {
            List<Case> caseObj = [SELECT Id, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Sales_Booking__c, Amount__c, Mode_of_payment__c,Remarks__c, 
                                  Wallet_Network__c,Currency_Crypto__c,Transaction_Hash__c,Wallet_Address__c,Wallet_Owner__c,USDT_Rate__c,USDT_Amount__c,Date_of_Transfer__c FROM Case WHERE Id =: caseId LIMIT 1]; //mo added crypto fields
            if(!caseObj.isEmpty()){
                result.put('status', 'success');
                result.put('customerUnitId', caseObj[0].Existing_Customer_Unit__c);
                result.put('salesBookingId', caseObj[0].Existing_Customer_Unit__r.Sales_Booking__c);
                result.put('amount', caseObj[0].Amount__c);
                result.put('modeOfPayment', caseObj[0].Mode_of_payment__c);
                //mo USDT Crypto Changes
                result.put('caseObj', caseObj[0]);
                //mo USDT Crypto Changes end
            }else{
                result.put('status', 'error');
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
    
    public class GL_Result {
        @AuraEnabled
        public String responseMsg { get;set; }
        @AuraEnabled
        public String IdOrErrorMsg { get;set; }
    }
    
    public class Result {
        @AuraEnabled
        public String responseMsg { get;set; }
        @AuraEnabled
        public String IdOrErrorMsg { get;set; }
        @AuraEnabled
        public String navToRec { get;set; }
        @AuraEnabled
        public String OperValue { get;set; }
        @AuraEnabled
        public List<Customer_Unit__c> unitRecordList { get;set; }
        @AuraEnabled
        public List<Receipt_Method__c> receiptMethods { get;set; }
        @AuraEnabled
        public List<Payment_Line_Item__c> paymentLineItems { get;set; }
        //@AuraEnabled
        //public List<Bank_Master__c> bankmasterRecords { get;set; }
    }

    // Added by Vikas
    @AuraEnabled(cacheable=true)
    public static Decimal getServiceChargePercent() {
        try {
            AppSetting__mdt setting = [SELECT TextValue__c FROM AppSetting__mdt WHERE DeveloperName = 'Service_charge_percent' LIMIT 1];
            return Decimal.valueOf(setting.TextValue__c);

        } catch (Exception e) { return 2.5;}
    }

    @AuraEnabled(cacheable=true)
    public static AppSetting__mdt getMetadataValue(String developerName) {
        return [SELECT MasterLabel, TextValue__c,Boolean_Value__c,Long_Text_Area_Value__c FROM AppSetting__mdt WHERE DeveloperName = :developerName LIMIT 1];
    }

    @AuraEnabled(cacheable=true)
    public static List<String> getThirdPartyMOP(String developerName) {
        List<AppSetting__mdt> rows =  [SELECT MasterLabel, TextValue__c,Boolean_Value__c,Long_Text_Area_Value__c 
                                       FROM AppSetting__mdt WHERE DeveloperName = :developerName LIMIT 1];
        List<String> thirdPartyMOPList = rows.isEmpty() ? null : rows[0].Long_Text_Area_Value__c.split(',');
        return thirdPartyMOPList;
    }

}