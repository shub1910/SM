public without sharing class CreateEOIReceiptCtrl 
{    
    @AuraEnabled(cacheable=true)
    public static List < customValueWrapper> pickListValueDynamically(sObject customObjInfo, string SELECTPicklistApi) {
        Schema.DescribeSObjectResult objDescribe = customObjInfo.getSObjectType().getDescribe();    
        Map <String, Schema.SObjectField> customFieldMap = objDescribe.fields.getMap();      
        list < Schema.PicklistEntry> custPickValues = customFieldMap.get(SELECTPicklistApi).getDescribe().getPickListValues();
        list < customValueWrapper> customObjWrapper = new list < customValueWrapper> ();
        for (Schema.PicklistEntry myCustPick: custPickValues) {
            customValueWrapper selectOptionValueWrapper = new customValueWrapper();
            selectOptionValueWrapper.label = myCustPick.getLabel();
            selectOptionValueWrapper.value = myCustPick.getValue();
            customObjWrapper.add(selectOptionValueWrapper);
        }
        return customObjWrapper;
    }

    @AuraEnabled
    public static Currency_Conversion_Rate__c getCorporateRate(String fromCurr) {
    List<Currency_Conversion_Rate__c> rates = [
        SELECT Rate__c, Rate_Date__c 
        FROM Currency_Conversion_Rate__c 
        WHERE From_Currency__c = :fromCurr 
        AND To_Currency__c = 'AED' 
        ORDER BY Rate_Date__c DESC 
        LIMIT 1
    ];
    
    return rates.isEmpty() ? null : rates[0];
    }
    
    @AuraEnabled
    public static string getEoiDetails(List<String> list_EoIds) {
        string str_EOId;
        if(!list_EoIds.IsEmpty()) {
            for(string str_Eoids :list_EoIds) {
                str_EOId = str_Eoids; 
            }
        } else {
            str_EOId = 'Please Select the valid EOI';
        }       
        return str_EOId;
    }
    
    @AuraEnabled
    public static EOI__c getEOItoreceiptDetails(list<string> list_EoId) {
        EOI__c objEoIid = new EOI__c();
        objEoIid = [SELECT Id,Name,Deposit_Amount__c,Mode_of_Payment__c,Cheque_Date__c,Cheque__c,
        Payment_Reference__c,Remarks__c,Bank_Master__c,Bank_Trxn__c,Bank_Transfer_Date__c, Project__c, Project__r.Name, Account__c,Account__r.Name,Project__r.Operating_Unit__r.Name,Project__r.Operating_Unit__c FROM EOI__c WHERE Id IN: list_EoId];
        return objEoIid;
    }
    
    @AuraEnabled
    public static string SaveReceiptdetails(String ReceiptId, String EOIds, String str_mdpymnt, Double depositAmount, String receiptMethodId, String receiptMethodName) {
        List<Receipt__c> list_updtRecpts = new List<Receipt__c>();
        try {
            for(Receipt__c objReceipt : [SELECT Id,Name,EOI__c FROM Receipt__c WHERE Id =: ReceiptId]) {
                objReceipt.EOI__c = EOIds;
                objReceipt.Mode_of_Payment__c = str_mdpymnt;
                objReceipt.Receipt_Category__c = 'EOI';
                objReceipt.Receipt_Amount_Number__c = depositAmount;
                objReceipt.Unidentified__c = true;
                objReceipt.Receipt_Method_ID__c = receiptMethodId;
                objReceipt.Receipt_Method_Name__c = receiptMethodName;
                objReceipt.GL_Date__c = System.today();
                list_updtRecpts.add(objReceipt); 
            }
            
            if(!list_updtRecpts.IsEmpty()) {
                UPDATE list_updtRecpts;
            }
            return 'success';
        } catch(Exception e) {
            String errMsg = e.getMessage().substringBetween('EXCEPTION,', ': [');
            errMsg = String.isNotBlank(errMsg) ? errMsg : e.getMessage();
            return errMsg;
        } 
    }

    @AuraEnabled
    public static ResultReceipt createReceipt(String newReceiptString, String selectedReceiptMethodValue, String ReceiptAmount){
        System.debug('createReceipt newReceiptString ::::: '+ newReceiptString);
        System.debug('createReceipt ReceiptAmount ::::: '+ ReceiptAmount);
        ResultReceipt resultRec = new ResultReceipt();

        List<Receipt_Method__c> receiptMethodList = [SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE  Receipt_Method_ID__c =:selectedReceiptMethodValue LIMIT 1];
        try {
            Receipt__c newReceiptRecord = (Receipt__c) JSON.deserialize(newReceiptString, Receipt__c.class);
            System.debug('createReceipt newReceiptRecord ::::: '+ newReceiptRecord);
            System.debug('createReceipt receiptMethodList ::::: '+ receiptMethodList);

            if( newReceiptRecord.Currency__c == 'AED') {
                if (newReceiptRecord.Exchange_Rate_Date__c == null) {
                    newReceiptRecord.Exchange_Rate_Date__c = Date.today();
                }
            }
            newReceiptRecord.Receipt_Amount_Number__c =Decimal.valueOf(ReceiptAmount);
            if(receiptMethodList != null && receiptMethodList.size() > 0){
                newReceiptRecord.Receipt_Method_Name__c = receiptMethodList[0].Name;//selectedReceiptMethodName;
                newReceiptRecord.Receipt_Method_Id__c = receiptMethodList[0].Receipt_Method_ID__c;//selectedReceiptMethodId;
                newReceiptRecord.Receipt_Method__c = receiptMethodList[0].Id;//Added by Komal S
            }

            if( newReceiptRecord.Currency__c == 'AED') {
                if(String.isBlank(String.valueOF(newReceiptRecord.Exchange_Rate__c)) ){
                    newReceiptRecord.Exchange_Rate__c=1;
                }
            }

            INSERT newReceiptRecord;
            System.debug('newReceiptRecord ::::: '+ newReceiptRecord.Id);
            resultRec.responseMsg = 'success';
            resultRec.IdOrErrorMsg = newReceiptRecord.Id;
        } catch(exception e){
            resultRec.responseMsg = 'error';
            String err='';
            if(e.getMessage().indexOf(':')< e.getMessage().lastIndexOf(':'))
                err = e.getMessage().substring(e.getMessage().indexOf(':'), e.getMessage().lastIndexOf(':'));
            else
                err = e.getMessage();
            resultRec.IdOrErrorMsg = err;// e.getMessage();
        }
        return resultRec;
    }


    @AuraEnabled
    public static List<Receipt_Method__c> getReceiptMethodsByOperatingUnit(Id operatingUnitId,String paymentMode) {
        // Query the Receipt_Method__c records related to the Operating_Unit__c
        String operatingUnit15CharId = String.valueOf(operatingUnitId).substring(0, 15);
        List<Receipt_Method__c> receiptMethods = [SELECT Id, Name,Operation_Unit_Name__c , Operating_Unit__c , Business_Unit__c, Business_Unit__r.Name FROM Receipt_Method__c WHERE Mode_Of_Payment__c =: paymentMode AND Business_Unit__c = :operatingUnit15CharId];
        System.debug('receiptMethods');
        // If no related Receipt Methods found, return all Receipt Methods
        // if (receiptMethods.isEmpty()) {
        //     receiptMethods = [SELECT Id, Name FROM Receipt_Method__c];
        // }
        
        return receiptMethods;
    }


    @AuraEnabled
    public static ResultReceipt getReceiptMethods(String projectId, String paymentMode){
        ResultReceipt resultRec = new ResultReceipt();
        Map<Id, Receipt_Method__c>  receiptMethodList = new Map<Id, Receipt_Method__c>();

        if(!String.isEmpty(paymentMode)){
            List<String> modeValues = new List<String>{paymentMode};
            if(paymentMode == 'Cheque'){
              modeValues.add('Check'); // Added by vikas - 02/03/26
              }


              if(paymentMode =='Bank Transfer'){
                    receiptMethodList = new Map<Id, Receipt_Method__c>  ([SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c =:paymentMode  AND  (BankAccount__r.Account_Type__c IN ('Escrow Account','Corporate Account'))]);
                    system.debug('2 RM_Lst3>>'+ receiptMethodList);
                   // receiptMethodList.addAll(RM_Lst3);
                    
                }else {
                     receiptMethodList = new Map<Id, Receipt_Method__c>  ([SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c IN :modeValues  ]);
                    //receiptMethodList = new Map<Id, Receipt_Method__c>  ([SELECT Id, Receipt_Method_ID__c, Name, BankAccount__c FROM Receipt_Method__c WHERE Mode_of_Payment__c =:paymentMode  ]);
                    system.debug('2 RM_Lst3>>'+ receiptMethodList);
                    //receiptMethodList.addAll(RM_Lst3);
                    
                }
               /* 

            if(paymentMode == 'Cash'){
                if(!String.isEmpty(projectId)){
                    receiptMethodList = new Map<Id, Receipt_Method__c>  ([SELECT Id, Name, Receipt_Method_ID__c, Mode_Of_Payment__c, Project__c 
                                                                        FROM Receipt_Method__c 
                                                                        WHERE Mode_Of_Payment__c = 'Cash'
                                                                        AND Project__c =:projectId]);
                } else {
                    receiptMethodList = new Map<Id, Receipt_Method__c>  ([SELECT Id, Name, Receipt_Method_ID__c, Project__c, Mode_Of_Payment__c 
                                                                        FROM Receipt_Method__c WHERE Mode_Of_Payment__c = 'Cash'
                                                                        AND Project__c = null]);
                }
            }else{
                if(!String.isEmpty(projectId)){
                    receiptMethodList = new Map<Id, Receipt_Method__c>  ([SELECT Id, Name, Receipt_Method_ID__c, Mode_Of_Payment__c, Project__c 
                                                                        FROM Receipt_Method__c 
                                                                        WHERE BankAccount__r.Account_Type__c IN ('Escrow Account','Corporate Account') AND Mode_Of_Payment__c =:paymentMode
                                                                        AND Project__c =:projectId]);
                } else {
                    receiptMethodList = new Map<Id, Receipt_Method__c>  ([SELECT Id, Name, Receipt_Method_ID__c, Project__c, Mode_Of_Payment__c 
                                                                        FROM Receipt_Method__c WHERE BankAccount__r.Account_Type__c IN ('Escrow Account','Corporate Account') AND Mode_Of_Payment__c =:paymentMode
                                                                        AND Project__c = null]);
                }
            }*/
        }
        System.debug('receiptMethodList>> '+ receiptMethodList);
        if(receiptMethodList != NULL && receiptMethodList.size()> 0){
            resultRec.responseMsg = 'success';
            resultRec.receiptMethods = receiptMethodList.values();
        } else {
            resultRec.responseMsg = 'no receipt method found.';
        }
        System.debug('resultRec>> '+ resultRec);
        return resultRec;
    }

    
    public class Wrapper{
        @AuraEnabled public string str_msg{get;set;}
        @AuraEnabled public string EoIIds{get;set;}
    }

    public class customValueWrapper {
        @auraEnabled public string label {get;set;}
        @auraEnabled public string value {get;set;}
    }

    public class ResultReceipt {
        @AuraEnabled public String responseMsg { get;set; }
        @AuraEnabled public String IdOrErrorMsg { get;set; }
        @AuraEnabled public List<Receipt_Method__c> receiptMethods { get;set; }
    }
}