public without sharing class BuyerDetailsLwcController { 
    
    //Venkatesh
    @AuraEnabled(cacheable=true)
    public static List<Payment_Line_Item__c> getPaymentLineItems(String accId){
        // query Payment_Line_Items
        List<Payment_Line_Item__c> plis = [SELECT Id, Name, Installment__c, Percent__c, Accelerated_Payment_Plan__c, Due_Amount__c, Paid__c
                                            FROM Payment_Line_Item__c
                                            WHERE Selected_Payment_Plan__r.Customer_Unit__r.Account__c = :accId
                                            AND Selected_Payment_Plan__r.Is_Active__c = true];
        
        return plis;
    }

    @AuraEnabled
    public static List<Case> getPopCases(String accId){
        List<Case> cases = [select Id, Subject from case 
                            where Account.Id = :accId and Subject like '%POP%'];
        
        return cases;
    }
    
    @AuraEnabled
    public static List<PicklistFieldDetails> getPicklistValueSet(){
        
        List<PicklistFieldDetails> lstPicklistField = new List<PicklistFieldDetails>();
        
        Schema.DescribeFieldResult fieldResult; 
        List<Schema.PicklistEntry> ple; 
        
        PicklistFieldDetails buyerType = new PicklistFieldDetails('buyerType');
        fieldResult = Buyer__c.Buyer_Type__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            buyerType.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(buyerType);
        
        PicklistFieldDetails nationality = new PicklistFieldDetails('nationality');
        fieldResult = Buyer__c.Nationality__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            nationality.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(nationality);
        
        PicklistFieldDetails country = new PicklistFieldDetails('country');
        fieldResult = Buyer__c.Country_of_Residence__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            country.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(country);
        
        PicklistFieldDetails mobileCodes = new PicklistFieldDetails('mobileCodes');
        fieldResult = Buyer__c.Country_Code__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            mobileCodes.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(mobileCodes);
        
        PicklistFieldDetails type = new PicklistFieldDetails('requestType');
        fieldResult = Case.Request_Type__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            type.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(type);
        
        PicklistFieldDetails rst = new PicklistFieldDetails('requestSubType');
        fieldResult = Case.Request_Sub_Type__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            rst.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(rst);
        
        PicklistFieldDetails relationType = new PicklistFieldDetails('relationType');
        fieldResult = Case.Relation_Type__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            relationType.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(relationType);
        
        PicklistFieldDetails title = new PicklistFieldDetails('title');
        fieldResult = Buyer__c.Title__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        title.picklistValueSet.add(new pickListValueSet('None', ''));
        for( Schema.PicklistEntry pe : ple) {
            title.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(title);
        
        PicklistFieldDetails jbCount = new PicklistFieldDetails('jbCount');
        for( Integer i =0; i<= 5; i++) {
            jbCount.picklistValueSet.add(new pickListValueSet(String.valueOf(i), String.valueOf(i)));
        }
        lstPicklistField.add(jbCount);
        
        PicklistFieldDetails channel = new PicklistFieldDetails('channel');
        fieldResult = Buyer__c.Channel__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            channel.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(channel);
        
         PicklistFieldDetails pfs = new PicklistFieldDetails('platformSource');
        fieldResult = Buyer__c.Platform_Source__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            pfs.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(pfs);
        
         PicklistFieldDetails medium = new PicklistFieldDetails('medium');
        fieldResult = Buyer__c.Medium__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            medium.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(medium);
        
        return lstPicklistField;
    }

    @AuraEnabled
    public static list<string> getDependantValuesOfRequestSubType(string requestTypeValue){
        map<string, set<string>> controllingInfo = new map<string, set<string>>();
        Schema.SObjectType objType = Schema.getGlobalDescribe().get('Case');
        Schema.DescribeSObjectResult describeResult = objType.getDescribe();
        Schema.DescribeFieldResult controllingFieldInfo = describeResult.fields.getMap().get('Request_Type__c').getDescribe();
        Schema.DescribeFieldResult dependentFieldInfo = describeResult.fields.getMap().get('Request_Sub_Type__c').getDescribe();
        List<Schema.PicklistEntry> controllingValues = controllingFieldInfo.getPicklistValues();
        List<Schema.PicklistEntry> dependentValues = dependentFieldInfo.getPicklistValues();
        for(Schema.PicklistEntry currControllingValue : controllingValues){
            controllingInfo.put(currControllingValue.getValue(), new Set<String>());
        }
        for(Schema.PicklistEntry currDependentValue : dependentValues){
            String jsonString = JSON.serialize(currDependentValue);
            MyPickListInfo info = (MyPickListInfo) JSON.deserialize(jsonString, MyPickListInfo.class);
            String hexString = EncodingUtil.convertToHex(EncodingUtil.base64Decode(info.validFor));
            Integer baseCount = 0;
            for(Integer curr : hexString.getChars()){
                Integer val = (curr >= 65)?(curr - 65 + 10):(curr - 48);
                    if((val & 8) == 8){
                        controllingInfo.get(controllingValues[baseCount + 0].getValue()).add(currDependentValue.getLabel());
                    }
                if((val & 4) == 4){
                    controllingInfo.get(controllingValues[baseCount + 1].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 2) == 2){
                    controllingInfo.get(controllingValues[baseCount + 2].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 1) == 1){
                    controllingInfo.get(controllingValues[baseCount + 3].getValue()).add(currDependentValue.getLabel());
                }
                baseCount += 4;
            }
            system.debug('controllingInfo '+controllingInfo);
        }
        set<string> pickLists = new set<string>();
        list<string> pickListss = new list<string>();
        for(set<string> s : controllingInfo.values()){
            if(controllingInfo.containsKey(requestTypeValue)){
                pickLists = (controllingInfo.get(requestTypeValue));
            }
        }
        pickListss.addAll(pickLists);
        system.debug('ssssss > '+pickLists);
        if(!pickListss.isEmpty())
            return pickListss;
        else
            return null;
    }

    @AuraEnabled
    public static list<string> getDependantValuesOfChannel(string channelValue){
        map<string, set<string>> controllingInfo = new map<string, set<string>>();
        Schema.SObjectType objType = Schema.getGlobalDescribe().get('Buyer__c');
        Schema.DescribeSObjectResult describeResult = objType.getDescribe();
        Schema.DescribeFieldResult controllingFieldInfo = describeResult.fields.getMap().get('Channel__c').getDescribe();
        Schema.DescribeFieldResult dependentFieldInfo = describeResult.fields.getMap().get('Platform_Source__c').getDescribe();
        List<Schema.PicklistEntry> controllingValues = controllingFieldInfo.getPicklistValues();
        List<Schema.PicklistEntry> dependentValues = dependentFieldInfo.getPicklistValues();
        for(Schema.PicklistEntry currControllingValue : controllingValues){
            controllingInfo.put(currControllingValue.getValue(), new Set<String>());
        }
        for(Schema.PicklistEntry currDependentValue : dependentValues){
            String jsonString = JSON.serialize(currDependentValue);
            MyPickListInfo info = (MyPickListInfo) JSON.deserialize(jsonString, MyPickListInfo.class);
            String hexString = EncodingUtil.convertToHex(EncodingUtil.base64Decode(info.validFor));
            Integer baseCount = 0;
            for(Integer curr : hexString.getChars()){
                Integer val = (curr >= 65)?(curr - 65 + 10):(curr - 48);
                    if((val & 8) == 8){
                        controllingInfo.get(controllingValues[baseCount + 0].getValue()).add(currDependentValue.getLabel());
                    }
                if((val & 4) == 4){
                    controllingInfo.get(controllingValues[baseCount + 1].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 2) == 2){
                    controllingInfo.get(controllingValues[baseCount + 2].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 1) == 1){
                    controllingInfo.get(controllingValues[baseCount + 3].getValue()).add(currDependentValue.getLabel());
                }
                baseCount += 4;
            }
            system.debug('controllingInfo '+controllingInfo);
        }
        set<string> pickLists = new set<string>();
        list<string> pickListss = new list<string>();
        for(set<string> s : controllingInfo.values()){
            if(controllingInfo.containsKey(channelValue)){
                pickLists = (controllingInfo.get(channelValue));
            }
        }
        pickListss.addAll(pickLists);
        system.debug('ssssss > '+pickLists);
        if(!pickListss.isEmpty())
            return pickListss;
        else
            return null;
    }

    @AuraEnabled
    public static list<string> getDependantValuesOfPlatformSource(string sourceValue){
        map<string, set<string>> controllingInfo = new map<string, set<string>>();
        Schema.SObjectType objType = Schema.getGlobalDescribe().get('Buyer__c');
        Schema.DescribeSObjectResult describeResult = objType.getDescribe();
        Schema.DescribeFieldResult controllingFieldInfo = describeResult.fields.getMap().get('Platform_Source__c').getDescribe();
        Schema.DescribeFieldResult dependentFieldInfo = describeResult.fields.getMap().get('Medium__c').getDescribe();
        List<Schema.PicklistEntry> controllingValues = controllingFieldInfo.getPicklistValues();
        List<Schema.PicklistEntry> dependentValues = dependentFieldInfo.getPicklistValues();
        for(Schema.PicklistEntry currControllingValue : controllingValues){
            controllingInfo.put(currControllingValue.getValue(), new Set<String>());
        }
        for(Schema.PicklistEntry currDependentValue : dependentValues){
            String jsonString = JSON.serialize(currDependentValue);
            System.debug('jsonString ::::: '+ jsonString);
            MyPickListInfo info = (MyPickListInfo) JSON.deserialize(jsonString, MyPickListInfo.class);
            System.debug('info ::::: '+ info);
            String hexString = EncodingUtil.convertToHex(EncodingUtil.base64Decode(info.validFor));
            Integer baseCount = 0;
            for(Integer curr : hexString.getChars()){
                Integer val = (curr >= 65)?(curr - 65 + 10):(curr - 48);
                    if((val & 8) == 8){
                        controllingInfo.get(controllingValues[baseCount + 0].getValue()).add(currDependentValue.getLabel());
                    }
                if((val & 4) == 4){
                    controllingInfo.get(controllingValues[baseCount + 1].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 2) == 2){
                    controllingInfo.get(controllingValues[baseCount + 2].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 1) == 1){
                    controllingInfo.get(controllingValues[baseCount + 3].getValue()).add(currDependentValue.getLabel());
                }
                baseCount += 4;
            }
            system.debug('controllingInfo '+controllingInfo);
        }
        set<string> pickLists = new set<string>();
        list<string> pickListss = new list<string>();
        for(set<string> s : controllingInfo.values()){
            if(controllingInfo.containsKey(sourceValue)){
                system.debug('here');
                pickLists = (controllingInfo.get(sourceValue));
            }
        }
        system.debug('pickLists '+pickLists);
        pickListss.addAll(pickLists);
        system.debug('ssssss > '+pickLists);
        if(!pickListss.isEmpty())
            return pickListss;
        else
            return null;
    }

    public class MyPickListInfo{
        public String validFor;
    }

    @AuraEnabled(cacheable=true)
    public static List<Payment_Line_Item__c> getUninvoicedPaymentLines(Id caseId) {
        // Step 1: Retrieve the Case record
        Case caseRecord = [SELECT Id, Existing_Customer_Unit__c FROM Case WHERE Id = :caseId LIMIT 1];

        if (caseRecord == null || caseRecord.Existing_Customer_Unit__c == null) {
            throw new AuraHandledException('No associated Customer Unit found for the case.');
        }

        // Step 2: Get Existing Customer Unit
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c 
                                                  WHERE Id = :caseRecord.Existing_Customer_Unit__c LIMIT 1];

        if (customerUnit == null || customerUnit.Id == null) {
            throw new AuraHandledException('No selected payment plan found for the customer unit.');
        }

        // Step 3: Get Active Selected Payment Plan (ensure it is active)
        Selected_Payment_Plan__c paymentPlan = [SELECT Id, Name FROM Selected_Payment_Plan__c 
                                                 WHERE Customer_Unit__c = :customerUnit.Id AND Is_Active__c = true LIMIT 1];

        if (paymentPlan == null) {
            throw new AuraHandledException('No active payment plan found for the selected customer unit.');
        }

        // Step 4: Retrieve Payment Line Items for the selected active Payment Plan where Invoice_Generated__c = false
        List<Payment_Line_Item__c> uninvoicedPaymentLines = [
            SELECT Id, Name, Payment_Date__c, Total_Amount_Incl_VAT__c, Selected_Payment_Plan__c,Installment__c, 
            	   Final_Amount__c, Invoice_Generated__c, Percent__c 
            FROM Payment_Line_Item__c 
            WHERE Selected_Payment_Plan__c = :paymentPlan.Id AND Invoice_Generated__c = false
        ];

        // Return the filtered list of uninvoiced payment lines
        System.debug('uninvoicedPaymentLines @-- ' + JSON.serializePretty(uninvoicedPaymentLines));
        update uninvoicedPaymentLines;

        return uninvoicedPaymentLines;
    }

    @AuraEnabled
    public static Result submitInvoices(List<Id> paymentLineItemIds, Id caseId) {
        Result resultRec = new Result();
        Map<id,id> resultMap = new Map<id,id>();
        System.debug('PaymentLineItemIds ::::: '+paymentLineItemIds);

        try {
			resultMap = ProfromaInvoiveCreationFromInstallment(paymentLineItemIds,true,caseId);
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


	public static Map<id,id> ProfromaInvoiveCreationFromInstallment(List<String> PaymentLineItemIdLst,Boolean isActual, Id caseId){
		Map<id,id> InstallmentInvoiveIdMap = new Map<id,id>();
		String query ='';

		List<Invoice__c> invListToInsert = new List<Invoice__c>();
		List<Invoice_Item__c> InvoiceItemListToInsert = new List<Invoice_Item__c>();
		List<Payment_Line_Item__c> plRecordsToUpdate = new List<Payment_Line_Item__c>();
		 Set<Id> failedPaymentTermsIdSet = new Set<Id>();
        
        system.debug('PaymentLineItemIdLst>>'+PaymentLineItemIdLst);

        if(PaymentLineItemIdLst!=null && PaymentLineItemIdLst.size()>0){
            
            query = 'SELECT Id, Name, Payment_Date__c, Milestone__c, Milestone__r.Type__c, Milestone__r.Name, Milestone__r.Event_Type__c, Installment__c,Final_Amount__c, ' +
'Milestone__r.Days__c, Milestone__r.Months__c, Invoice_Generated__c, VAT__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c,porformaInvoiceGenerationFailed__c, ' +
'Invoice_Status__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Sales_Booking__c, Due_Amount_Number__c,VAT_Rate__c, Payment_Milestone_Name__c,actualInvoiceGenerationFailed__c, ' +
'Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c,isProformaInvoiceGenerated__c, ' +
'Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, Paid_Amount_Number__c, Selected_Payment_Plan__r.Customer_Unit__c,'+
'(SELECT Id, Name, Sync_Invoice_to_Oracle__c, Payment_Term__r.Invoice_Generated__c,Invoice_Category__c,Auto_created_by_Batch__c,Payment_Term__r.Payment_Date__c,Due_Amount_Inclusive_VAT__c FROM Invoices__r WHERE Invoice_Status__c != \'Canceled\')' +
'FROM Payment_Line_Item__c WHERE  Selected_Payment_Plan__r.Is_Active__c = true AND '+
' Selected_Payment_Plan__r.Customer_Unit__r.Unit_Active__c = \'Yes\' and id in:PaymentLineItemIdLst '+
' AND (Selected_Payment_Plan__r.Sales_Booking__r.Token_Acknowledgement__c=true OR Selected_Payment_Plan__r.Sales_Booking__r.Is_Migrated__c=true)';

            System.debug('Inside Start query '+query);
            
        }
        
        List<Payment_Line_Item__c> paymentTermList = Database.query(query);   
		 System.debug('paymentTermList>>'+paymentTermList.Size());  
		Map<Id,Payment_Line_Item__c> paymentTermRecordsMap = new Map<Id,Payment_Line_Item__c>(paymentTermList);
            
		  for(Payment_Line_Item__c pli : paymentTermList) {
				Invoice__c invoiceRec = new Invoice__c();
                invoiceRec.Case__c = caseId;
				invoiceRec.Invoice_Type__c = 'Invoice';
                invoiceRec.Sales_Booking__c = pli.Selected_Payment_Plan__r.Sales_Booking__c;
                invoiceRec.Currency__c = (pli.Selected_Payment_Plan__r.Sales_Booking__c != null && pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__c != null) ? pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c : pli.Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c;
                invoiceRec.Installment_No__c = pli.Installment__c;
                invoiceRec.Invoice_Description__c =pli.Installment__c=='DP'?'DP':'Installment';
                invoiceRec.Customer_Unit__c = pli.Selected_Payment_Plan__r.Customer_Unit__c;
                invoiceRec.Payment_Term__c = pli.Id;
                invoiceRec.Invoice_Due_Date__c = pli.Payment_Date__c;
                invoiceRec.Invoice_Category__c = (isActual == false) ? 'Proforma' : 'Actual';
                invoiceRec.Validated__c =(isActual == true) ? true : false;
                invoiceRec.Billing_Date__c = (isActual == true) ? System.today() : (pli.Payment_Date__c<System.today()?System.today():pli.Payment_Date__c);
				invoiceRec.GL_Date__c = (isActual == true) ? System.today() : (pli.Payment_Date__c<System.today()?System.today():pli.Payment_Date__c);
				//transaction type will be added on beforeInsert trigger.
                invListToInsert.add(invoiceRec);   

		  }    

		  //Invoice insert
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
				system.debug('errors>>'+errors);
		    }
        // Calling ReceiptAutoApplyButtonController Class
          Case case1 = [SELECT ID, Existing_Customer_Unit__c FROM Case WHERE ID = :caseId LIMIT 1];    
        ReceiptAutoApplyButtonController.autoApplyReceiptsOverCustomerUnit(case1.Existing_Customer_Unit__c);
             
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
                    invoiceItemRec.Item_Type__c = 'Payment plan Invoices';
                    invoiceItemRec.Currency__c = inv.Currency__c;
                    InvoiceItemListToInsert.add(invoiceItemRec);    
                }	
            }
            
            if(InvoiceItemListToInsert.size() > 0){
                Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
                List<Database.SaveResult> srs  = database.insert(InvoiceItemListToInsert, false);
                for(Integer i = 0; i < srs.size(); i++){
                    if(!srs[i].isSuccess()){
                        errors.put(InvoiceItemListToInsert[i].Invoice__c , srs[i].getErrors());
                    }
					
                }
				system.debug('2 errors>>'+errors);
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
                updatePaymentLineItemsAsync(serializedPlRecords);
                /*Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
                List<Database.SaveResult> srs  = database.update(plRecordsToUpdate, false);
                for(Integer i = 0; i < srs.size(); i++){
                    if(!srs[i].isSuccess()){
                        errors.put(plRecordsToUpdate[i].Id , srs[i].getErrors());
                    }  
                }*/
				//system.debug('3 errors>>'+errors);
            }

        
		return InstallmentInvoiveIdMap;
	}
    //new future method to prevent query 101 error
    @future(callout=false)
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
            Map<Id, Id> invoiceMap = ProfromaInvoiveCreationFromInstallment(paymentTermIds, true,null);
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

    public class Result {
        @AuraEnabled
        public String responseMsg { get;set; }
        @AuraEnabled
        public String IdOrErrorMsg { get;set; }
        @AuraEnabled
        public string recId { get;set; }
    }
    
    @AuraEnabled
    public static DocumentsWrapper getDocumentsToUpload(String supportProcess){
        DocumentsWrapper obj = new DocumentsWrapper();
        
        obj.lstIndividual = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                             Language
                             FROM CRM_Mandatory_Document__mdt where Buyer_Type__c = 'Individual' AND Support_Process__c =: supportProcess];
         
        obj.lstCorporate = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                             Language
                             FROM CRM_Mandatory_Document__mdt where Buyer_Type__c = 'Corporate' AND Support_Process__c =: supportProcess];
        
        obj.lstAdditionalDocs = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                                 Language
                                 FROM CRM_Mandatory_Document__mdt  where
                                 Support_Process__c =:supportProcess AND Buyer_Type__c = '' AND Document_Type__c != 'Seller POA' AND  Document_Type__c != 'Buyer POA'];
        
        
        return obj;
    }
    
    public class DocumentsWrapper{
        @AuraEnabled
        public List<CRM_Mandatory_Document__mdt> lstIndividual;
        
        @AuraEnabled
        public List<CRM_Mandatory_Document__mdt> lstCorporate;
        
        @AuraEnabled
        public List<CRM_Mandatory_Document__mdt> lstAdditionalDocs;
        
    }
    
    @AuraEnabled
    public static BuyersDetails getExistingBuyers(Id recId){
        
        BuyersDetails obj = new BuyersDetails();
        
        Customer_Unit__c cu = [Select Id, Sales_Booking__c from Customer_Unit__c where Id = : recId limit 1];
        
        obj.sb = [Select Id from Sales_Booking__c where Id = : cu.Sales_Booking__c limit 1];
        
        obj.lstJointBuyer = new List<Buyer__c>();
        
        for(Buyer__c byr : [SELECT Id, Name, Buyer_Type__c, City__c, Date_of_Birth__c, Email__c, First_Name__c, Mobile__c, Primary_Party__c,
                            Party_Type__c, Last_Name__c, Company__c, Country_Code__c, Nationality__c, Country_of_Residence__c,
                            Passport_Number__c, Visa_Number__c, Trade_License_Expiry_Date__c, Trade_License_Number__c,
                            Country_of_Registration__c, Address_Line_1__c, Address_Line_2__c, Case__c, Action_Type__c, In_Process__c,
                            Ownership_Percentage__c, Passport_Expiry_Date__c, Visa_Expiry_Date__c
                            from Buyer__c where Sales_Booking__c = :obj.sb.Id ]){
                                
                                if(byr.Primary_Party__c){
                                    obj.primaryBuyer = byr;
                                }else{
                                    obj.lstJointBuyer.add(byr);  
                                }
                                
                            }
        
        return obj;
    }
    
    @AuraEnabled
    public static BuyersDetails createBuyer(BuyerWrapper primaryBuyer, List<BuyerWrapper> lstJointBuyers, SRInfo srInfoObj, List<String> lstDlt){
        Savepoint sp = Database.setSavepoint(); 
        Map<String,String>  result;
        try{
            System.debug('check sr '+srInfoObj);
            Customer_Unit__c cu = getCustomerUnit(srInfoObj.customerUnitId);
            Sales_Booking__c sb = getSalesBooking(cu.Sales_Booking__c);
            System.debug('cu '+cu);
            if(lstDlt != null && lstDlt.size() > 0){
                Database.delete(lstDlt);
            }
            
            // creation of case record, Venkatesh
            RecordType caseRT = [SELECT Id, Name FROM RecordType WHERE DeveloperName = 'Assignment' AND SObjectType = 'Case' LIMIT 1];
            Case cse = new Case();
            
            if(!String.isBlank(srInfoObj.cseId)){
                cse.Id =  Id.valueOf(srInfoObj.cseId);
            }
            cse.RecordTypeId = caseRT.Id;
            cse.Buyer_Type__c = srInfoObj.buyerType;
            cse.No_of_Joint_Buyers__c = srInfoObj.jointBuyersCount;
            cse.Request_Type__c = srInfoObj.requestType;
            cse.Request_Sub_Type__c = srInfoObj.suRequestType;
            cse.Relation_Type__c = srInfoObj.relation;
            cse.Is_Buyer_POA__c = srInfoObj.isBuyerPOA;
            cse.Is_Seller_POA__c = srInfoObj.isSellerPOA;
            cse.Court_Orders__c = srInfoObj.courtOrders;
            //cse.Status = 'Under Approval';//'Submitted';
            cse.Assignment_Fee__c = srInfoObj.assignmentFee; 
           // cse.SOA_Balance_Amount__c = srInfoObj.balanceToPay; 
            cse.Assignment_Fee_Wave_Off__c = srInfoObj.assignmentFeeWaveOff;
            cse.Paid_Percent_On_Customer_Unit__c = cu.Paid_Percentage__c;
            //cse.Origin = 'Email';//'Salesforce';
            cse.Is_Buyer_Type_Is_UAE_Resident__c = srInfoObj.buyerTypeCountryOfResidence;
            if(cse.Assignment_Fee_Wave_Off__c){
                cse.Assignment_Fee__c = 0;
            }

            if(srInfoObj.isBuyerPOA == true || srInfoObj.isSellerPOA == true){
                cse.Status = 'Pending with Legal Team';
            }else{
                cse.Status = 'Pending for Finance';
            }
            
          //  System.debug('assignment fees '+srInfoObj.assignmentFee +' >>>> '+cse.SOA_Balance_Amount__c);
            
            if(srInfoObj.agencyAvailable){
                if(!String.isBlank(srInfoObj.agencyId)){
                    cse.Agency__c = srInfoObj.agencyId;
                    
                }else{
                    cse.Unregistered_Agency_Name__c = srInfoObj.untrackedAgency;
                }
            }
            
            cse.Existing_Customer_Unit__c = srInfoObj.customerUnitId;
            
            List<Customer_Unit__c> lstCU = [Select Id, Sales_Booking__r.Sales_Type__c, Account__c,Sellable_Area_Number_Sqft__c,Sellable_Area_Number_SQM__c
                                            from Customer_Unit__c where Id =: srInfoObj.customerUnitId limit 1];
            if(lstCU.size() > 0){
                cse.Property_Status__c = lstCU[0].Sales_Booking__r.Sales_Type__c;
                /* if(srInfoObj.suRequestType == 'Deceased'){
                    Account accRec = new Account();
                    accRec.Id = lstCU[0].Account__c;
                    accRec.Deceased__c = true;
                    update accRec;
                } */
            }
           
            //Venkatesh - Resale module
            Id leadId;
            Id leadRecTypeId = null;
            if(srInfoObj.buyerType == 'Individual'){
                leadRecTypeId = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Lead' and DeveloperName = 'Person_Lead' limit 1].Id;
            }else if(srInfoObj.buyerType == 'Corporate'){
                leadRecTypeId = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Lead' and DeveloperName = 'Business_Lead' limit 1].Id;
            }

            list<Lead> duplicateLead = [SELECT Id,MobilePhone,FirstName,LastName,OwnerId FROM Lead WHERE RecordTypeId =:leadRecTypeId AND MobilePhone = :primaryBuyer.buyer.Mobile__c];
            System.debug('duplicateLead ::::: '+ duplicateLead);
            if(duplicateLead != NULL && duplicateLead.size() > 0){
                leadId = duplicateLead[0].Id;
            }
            if(leadId == null){
                Lead leadRec = new Lead();
                
                if(srInfoObj.buyerType == 'Individual'){
                        
                    leadRec.FirstName =  primaryBuyer.buyer.First_Name__c;
                    leadRec.LastName =  primaryBuyer.buyer.Last_Name__c;
                    leadRec.Date_of_Birth__c = primaryBuyer.buyer.Date_of_Birth__c;
                    leadRec.Country_of_Residence__c = primaryBuyer.buyer.Country_of_Residence__c;
                    leadRec.Passport__c = primaryBuyer.buyer.Passport_Number__c;
                    leadRec.Nationality__c = primaryBuyer.buyer.Nationality__c;
                    //added by karishma 2024-07-15
                    leadRec.Passport_Expiry_Date__c = primaryBuyer.Buyer.Passport_Expiry_Date__c;
                    //leadRec.LeadSource = 'Resale' ; //Venkatesh
                    //leadRec.Visa_Number__c = primaryBuyer.Buyer.Visa_Number__c;
                    //leadRec.Visa_Expiry_Date__c = primaryBuyer.Buyer.Visa_Expiry_Date__c;
                    leadRec.RecordTypeId = leadRecTypeId;
                }else if(srInfoObj.buyerType == 'Corporate'){
                    
                    leadRec.LastName = primaryBuyer.buyer.Company__c;
                    leadRec.Company_Registration_Date__c =primaryBuyer.buyer.Company_Registration_Date__c;
                    leadRec.Country_of_Registration__c = primaryBuyer.buyer.Country_of_Registration__c;
                    leadRec.Trade_License_Number__c = primaryBuyer.buyer.Trade_License_Number__c;
                    leadRec.Trade_License_Expiry_Date__c = primaryBuyer.buyer.Trade_License_Expiry_Date__c;
            
                    leadRec.RecordTypeId = leadRecTypeId;
                }
                
                leadRec.Email =  primaryBuyer.buyer.Email__c;
                leadRec.Mobile_Country_Code__c = primaryBuyer.buyer.Country_Code__c;
                leadRec.MobilePhone =  primaryBuyer.buyer.Mobile__c;
                
                leadRec.Address_Line_1__c = primaryBuyer.buyer.Address_Line_1__c;
                leadRec.Address_Line_2__c = primaryBuyer.buyer.Address_Line_2__c;
                leadRec.City__c = primaryBuyer.buyer.City__c;
                //leadRec.Sync_Customer_to_Oracle__c = true;
            
            
                /* leadRec.LeadSource  = primaryBuyer.Buyer.Channel__c;
                
                leadRec.Platform_Source__c = primaryBuyer.Buyer.Platform_Source__c;
                leadRec.Medium__c = primaryBuyer.Buyer.Medium__c; */
                //leadRec.Operating_Unit__c = sb.Project__r.Operating_Unit__c;
                leadRec.OwnerId = sb.OwnerId;
                System.debug('Creating Lead '+leadRec);
                insert leadRec;
                
                
                leadId = leadRec.Id;
            }
            
            cse.Lead__c = leadId;
            List<Customer_Unit__c> lstCUToUpsert = new List<Customer_Unit__c>();
            
            //Customer_Unit__c cu = getCustomerUnit(srInfoObj.customerUnitId);
            //
            
            
            if(srInfoObj.isBuyerPOA == true || srInfoObj.isSellerPOA == true){
                cu.Status__c = 'Assignment Pending with Legal';
            }else{
                cu.Status__c = 'Assignment Pending with CRM';
            }
            lstCUToUpsert.add(cu);

            //New Sales Booking 
            //Sales_Booking__c sb = getSalesBooking(cu.Sales_Booking__c);

            // sb.Deal_Status__c = 'Transferred';

             //result =  BookingCreatorService.createNewBookingFromCustomerUnit(cu.Id,leadId);
                        
           
           

            // List<Sales_Booking__c> salesBookingListToUpsert = new List<Sales_Booking__c>();
            
            // salesBookingListToUpsert.add(sb);
            // upsert salesBookingListToUpsert;
            upsert lstCUToUpsert;
            /*
            // NEw Customer Unit 
            Customer_Unit__c newCU = cu.clone(false, false, false, false);
            newCU.Sales_Booking__c = newSB.Id;
            System.debug('Check Selleing price >>>>>> '+ newCU.Selling_Price_Number__c+'     >> '+newCU.Selling_price_in_words__c );
            newCU.Selling_price_in_words__c = '';
            newCU.Customer_Code__c  = '';//Customer_Unit_Code__c
            newCU.Status__c = 'Assignment Initiated';
            //newCU.Account__c = accId;
            system.debug('Sellable Area Number > '+cu.Sellable_Area_Number_Sqft__c+' '+cu.Sellable_Area_Number_SQM__c);
            newCU.Sellable_Area_Number_Sqft__c = cu.Sellable_Area_Number_Sqft__c;
            newCU.Sellable_Area_Number_SQM__c = cu.Sellable_Area_Number_SQM__c;
            if(newSB.Project__c != NULL && newSB.Project__r.Country__c == 'United Arab Emirates'){
                newCU.Registration_Fees_Number__c = 0;
                newCU.Registration_Percent__c = 0;
                newCU.Registration_Fees_with_VAT__c = 0 ;
                if(cu.Selling_Price_Inclusive_VAT__c != null && cu.Other_Charges_Number__c != null){
                    newCU.Net_Amount_Number__c = cu.Selling_Price_Inclusive_VAT__c + cu.Other_Charges_Number__c;
                }
            }
            lstCUToUpsert.add(newCU);
            

            upsert lstCUToUpsert;
            
            newCU.Customer_Code__c = [Select Id, Customer_Unit_Code__c from Customer_Unit__c where Id =: newCU.Id limit 1].Customer_Unit_Code__c;
            
            update newCU;**/


            cse.Sales_Booking__c = sb.Id;
        //     if(!result.isEmpty()){
        //     cse.New_Sales_Booking__c = result.get('newBooking');
        //     cse.New_Customer_Unit__c = result.get('newUnit');
        //  }
            
            
            System.debug('check case Id >>> '+ cse.Id);
            System.debug('check case '+ cse);
                        
            Map<Id, Document__c> documentMap = new Map<Id, Document__c>();
            
            cse.AccountId = cu.Account__c;
            cse.Subject = 'SR-Assignment-Resale ';
            cse.OwnerId = UserInfo.getUserId();
            upsert cse;
            
            cse = [Select Id, CaseNumber from Case where Id = : cse.Id limit 1];
            
			cse.Subject = 'SR-Assignment-Resale-'+String.valueOf(cse.CaseNumber);      
            System.debug('Check case subject >> '+cse.Subject);
            update cse;

            // Attaching Additonal doc with case
            /*if(srInfoObj.isBuyerPOA){
                for(String poaDocId : srInfoObj.buyerPOA){
                    Document__c docu = new Document__c();
                    docu.Id = poaDocId;
                    docu.Case__c = cse.Id;
                    
                    System.debug('Check buyer poa '+docu);
                    System.debug('Check DOcument Id >>>>>>>> '+docu.Id);
                    
                    documentMap.put(docu.Id, docu);
                }
            }
            
            if(srInfoObj.isSellerPOA){
                for(String poaDocId : srInfoObj.sellerPOA){
                    Document__c docu = new Document__c();
                    docu.Id = poaDocId;
                    docu.Case__c = cse.Id;
                    
                    documentMap.put(docu.Id, docu);
                }
            }
            
            for(String docId : srInfoObj.additinalDocs){
                Document__c doc = new Document__c();
                doc.Id = docId;
                doc.Case__c = cse.Id;
                System.debug('Check DOcument Id >>>>>>>> '+doc.Id);
                
                documentMap.put(doc.Id, doc);
            }*/
            
            //primaryBuyer.buyer.Account__c = accId;
            primaryBuyer.buyer.Case__c = cse.Id;
            primaryBuyer.buyer.Primary_Party__c = true;
            if(srInfoObj.buyerType == 'Individual'){
                primaryBuyer.buyer.Name = primaryBuyer.buyer.First_Name__c +' '+primaryBuyer.buyer.Last_Name__c;
            }else{
                primaryBuyer.buyer.Name = primaryBuyer.buyer.Company__c;
            }
            System.debug('check buyer name >>>> '+primaryBuyer.buyer.Name);
            // primaryBuyer.buyer.Sales_Booking__c = result.get('newBooking');
            upsert primaryBuyer.buyer;
            System.debug(primaryBuyer.buyer.Id);
            
           
            if(primaryBuyer.docList != null){
                System.debug('primaryBuyer.docList ::::: '+ primaryBuyer.docList);
                List<ContentDocumentLink>  contentDocumentlist = New List<ContentDocumentLink>();
                for(DocList doc : primaryBuyer.docList){
                    System.debug('>> '+doc);
                    if(!String.isBlank(doc.documentId)){
                        
                       /* Document__c docu = new Document__c();
                        docu.Buyer__c = primaryBuyer.buyer.Id;
                        docu.Id = doc.documentId;
                        //docu.Document_Type__c = doc.docName;
                        documentMap.put(docu.Id, docu);*/
                        contentDocumentlist.add(new ContentDocumentLink(
                            ContentDocumentId = doc.docId,
                            LinkedEntityId = primaryBuyer.buyer.Id,
                            ShareType = 'V',
                            Visibility = 'AllUsers'
                        ));
                    }
                }
                if(contentDocumentlist.size() > 0){
                    insert contentDocumentlist;
                }
            }
            
            // joint buyers
            List<Buyer__c> jbList = new List<Buyer__c>();
            
            for(BuyerWrapper jb : lstJointBuyers){
                if(srInfoObj.buyerType == 'Individual'){
                    jb.buyer.Name = jb.buyer.First_Name__c +' '+jb.buyer.Last_Name__c;
                }
                //jb.buyer.Account__c = jb.acc.Id;
                jb.buyer.Sales_Booking__c = result.get('newBooking');
                jb.buyer.Case__c = cse.Id; 
                jbList.add(jb.buyer);
            }
            
            upsert jbList;
            System.debug('lstJointBuyers ::::: '+ lstJointBuyers);
            List<ContentDocumentLink>  contentDocumentJointBuyersList = New List<ContentDocumentLink>();
            for(BuyerWrapper jb : lstJointBuyers){
                System.debug('jb ::::: '+ jb);
                if(jb.docList != null){
                    for(DocList doc : jb.docList){
                        
                        if(!String.isBlank(doc.docId)){
                            /*Document__c docu = new Document__c();
                            docu.Buyer__c = jb.buyer.Id;
                            docu.Id = doc.documentId;
                            System.debug('Check DOcument Id >>>>>>>> '+ docu.Id);
                            
                            documentMap.put(docu.Id, docu);*/
                            contentDocumentJointBuyersList.add(new ContentDocumentLink(
                                ContentDocumentId = doc.docId,
                                LinkedEntityId = jb.buyer.Id,
                                ShareType = 'V',
                                Visibility = 'AllUsers'
                            ));
                            
                        }
                    }
                }
            }
            
            //update documentMap.values();
            if(contentDocumentJointBuyersList.size() > 0){
                insert contentDocumentJointBuyersList;
            }
            
            
            


            
            BuyersDetails obj =new BuyersDetails();
            obj.caseId = cse.Id;
            obj.success='success';
            
            return obj; 
         }catch(Exception e){
            System.debug('Exception Raised '+e.getLineNumber() +'     '+e.getMessage());
            Database.rollback(sp);
            BuyersDetails obj =new BuyersDetails();
            obj.success='error';
            
            return obj;
        }
        
    }
    
    @AuraEnabled
    public static BuyersDetails saveDraft(BuyerWrapper primaryBuyer, List<BuyerWrapper> lstJointBuyers, SRInfo srInfoObj, List<String> lstDlt){
        try{
            System.debug('check lst '+lstDlt);
            
            if(lstDlt != null && lstDlt.size() > 0){
                Database.delete(lstDlt);
            }
            
            List<Document__c> documentLst = new List<Document__c>();
            Sales_Booking__c newSB; 
            Id accId;
            
            Set<Id> setBuyerIds = new Set<Id>();
            
            // creation of case record, Venkatesh
            RecordType caseRT = [SELECT Id, Name FROM RecordType WHERE DeveloperName = 'Assignment' AND SObjectType = 'Case' LIMIT 1];
            
            Case cse = new Case();
            
            if(!String.isBlank(srInfoObj.cseId)){
                cse.Id =  Id.valueOf(srInfoObj.cseId);
            }
            cse.RecordTypeId = caseRT.Id;
            cse.Buyer_Type__c = srInfoObj.buyerType;
            cse.No_of_Joint_Buyers__c = srInfoObj.jointBuyersCount;
            cse.Request_Type__c = srInfoObj.requestType;
            cse.Request_Sub_Type__c = srInfoObj.suRequestType;
            cse.Relation_Type__c = srInfoObj.relation;
            cse.Is_Buyer_POA__c = srInfoObj.isBuyerPOA;
            cse.Is_Seller_POA__c = srInfoObj.isSellerPOA;
            srInfoObj.courtOrders = srInfoObj.courtOrders != null ? srInfoObj.courtOrders : false;
            cse.Court_Orders__c = srInfoObj.courtOrders;
            cse.Status = 'Draft';// srInfoObj.caseStatus;
            cse.Assignment_Fee__c = srInfoObj.assignmentFee; 
            // cse.SOA_Balance_Amount__c = srInfoObj.balanceToPay; 
            srInfoObj.assignmentFeeWaveOff = srInfoObj.assignmentFeeWaveOff != null ? srInfoObj.assignmentFeeWaveOff : false;
            cse.Assignment_Fee_Wave_Off__c = srInfoObj.assignmentFeeWaveOff;
            srInfoObj.buyerTypeCountryOfResidence = srInfoObj.buyerTypeCountryOfResidence != null ? srInfoObj.buyerTypeCountryOfResidence : false;
            cse.Is_Buyer_Type_Is_UAE_Resident__c = srInfoObj.buyerTypeCountryOfResidence;
            if(cse.Assignment_Fee_Wave_Off__c){
                //cse.Assignment_Fee__c = 0;
                // create task
            }
            
            //System.debug('assignment fees '+srInfoObj.assignmentFee +' >>>> '+cse.SOA_Balance_Amount__c);
            
            if(srInfoObj.agencyAvailable){
                if(!String.isBlank(srInfoObj.agencyId)){
                    cse.Agency__c = srInfoObj.agencyId;
                    
                }else{
                    cse.Unregistered_Agency_Name__c = srInfoObj.untrackedAgency;
                }
            }
            
            cse.Existing_Customer_Unit__c = srInfoObj.customerUnitId;
            
            List<Customer_Unit__c> lstCU = [Select Id, Sales_Booking__r.Sales_Type__c
                                            from Customer_Unit__c where Id =: srInfoObj.customerUnitId limit 1];
            if(lstCU.size() > 0){
                cse.Property_Status__c = lstCU[0].Sales_Booking__r.Sales_Type__c;
            }
            
            // if the case status is draft
            /* if(srInfoObj.caseStatus == 'Draft'){
                upsert cse;

                BuyersDetails obj =new BuyersDetails();
                obj.caseId = cse.Id;
                obj.success='success';

                return obj; 

            }*/
            
            System.debug('cse: '+cse);
            System.debug('cse json: '+JSON.serialize(cse));
            
            upsert cse;
            
            // Attaching Additonal doc with case
            if(srInfoObj.isBuyerPOA && srInfoObj.buyerPOA != null){
                System.debug('srInfoObj.buyerPOA: '+srInfoObj.buyerPOA);
                for(String poaDocId : srInfoObj.buyerPOA){
                    Document__c docu = new Document__c();
                    docu.Id = poaDocId;
                    docu.Case__c = cse.Id;
                    
                    System.debug('Check buyer poa '+docu);
                    System.debug('Check DOcument Id >>>>>>>> '+docu.Id);
                    
                    documentLst.add(docu);
                }
            }
            
            if(srInfoObj.isSellerPOA && srInfoObj.sellerPOA != null){
                for(String poaDocId : srInfoObj.sellerPOA){
                    Document__c docu = new Document__c();
                    docu.Id = poaDocId;
                    docu.Case__c = cse.Id;
                    
                    System.debug('Check seller poa '+docu);
                    System.debug('Check DOcument Id >>>>>>>> '+docu.Id);
                    
                    documentLst.add(docu);
                }
            }
            
            if(srInfoObj.additinalDocs != null){
                for(String docId : srInfoObj.additinalDocs){
                    Document__c doc = new Document__c(Id = (Id)docId, Case__c = cse.Id);
                    System.debug('Check DOcument Id >>>>>>>> '+doc.Id);
                    
                    documentLst.add(doc);
                }
                
            }
            
            //primaryBuyer.buyer.Account__c = accId;
            primaryBuyer.buyer.Primary_Party__c = true;
            primaryBuyer.buyer.Case__c = cse.Id;
            if(srInfoObj.buyerType == 'Individual'){
                primaryBuyer.buyer.Name = primaryBuyer.buyer.First_Name__c +' '+primaryBuyer.buyer.Last_Name__c;
            }else{
                primaryBuyer.buyer.Name = primaryBuyer.buyer.Company__c;
            }
            System.debug('check buyer name >>>> '+primaryBuyer.buyer.Name);
            upsert primaryBuyer.buyer;
            System.debug(primaryBuyer.buyer.Id);
            setBuyerIds.add(primaryBuyer.buyer.Id);
            
            if(primaryBuyer.docList != null){
                for(DocList doc : primaryBuyer.docList){
                    System.debug('>> '+doc);
                    if(!String.isBlank(doc.docId)){
                        
                        Document__c docu = new Document__c();
                        docu.Buyer__c = primaryBuyer.buyer.Id;
                        docu.Id = doc.documentId;
                        //docu.Document_Type__c = doc.docName;
                        documentLst.add(docu);
                        
                    }
                    
                }
            }
            
            
            // joint buyers
            List<Buyer__c> jbList = new List<Buyer__c>();
            
            for(BuyerWrapper jb : lstJointBuyers){
                if(srInfoObj.buyerType == 'Individual'){
                    jb.buyer.Name = jb.buyer.First_Name__c +' '+jb.buyer.Last_Name__c;
                }
                
                jb.buyer.Case__c = cse.Id;
                
                jbList.add(jb.buyer);
            }
            
            upsert jbList;
            
            for(BuyerWrapper jb : lstJointBuyers){
                
                setBuyerIds.add(jb.buyer.Id);
                
                if(jb.docList != null){
                    for(DocList doc : jb.docList){
                        
                        if(!String.isBlank(doc.docId)){
                            Document__c docu = new Document__c();
                            docu.Buyer__c = jb.buyer.Id;
                            docu.Id = doc.documentId;
                            System.debug('Check DOcument Id >>>>>>>> '+ docu.Id);
                            
                            documentLst.add(docu);
                            
                        }
                    }
                }
            }
            
            List<Buyer__c> lstTodlt = [Select Id from Buyer__c where Case__c = :cse.Id AND Id not in:setBuyerIds];
            
            if(lstTodlt != null && lstTodlt.size() > 0){
                delete lstTodlt;
            }
            
            if(documentLst != null && !documentLst.isEmpty())   update documentLst;
            
            BuyersDetails obj =new BuyersDetails();
            obj.caseId = cse.Id;
            obj.success='success';
            
            return obj; 
        }catch(Exception e){
            System.debug('Exception Raised '+e.getMessage());
            
            BuyersDetails obj =new BuyersDetails();
            obj.success='error';
            
            return obj;
        }
        
    }


    @AuraEnabled
    public static Case createCase(Case record, String popCaseId, List<String> paymentLineItemIds) {
        System.debug('paymentLineItemIds = ' + paymentLineItemIds);
        if (record == null) {
            throw new AuraHandledException('Case record is null.');
        }

        if(record.Id == null) {
            record.Status = 'Draft';
            record.subject = 'SR-Assignment-Resale';
            record.RecordTypeId = Schema.SObjectType.case.getRecordTypeInfosByDeveloperName().get('Assignment').getRecordTypeId();
 
        } else{
            record.Status = 'Pending for Finance'; 
        }
        upsert record;

        if(String.isNotBlank(popCaseId)) {
            Case popCase = new Case(Id = popCaseId, Parent_Case__c = record.Id);
            update popCase;
        }

        //Venkatesh
        if(paymentLineItemIds != null && !paymentLineItemIds.isEmpty()) {
            List<Payment_Line_Item__c> plis = new List<Payment_Line_Item__c> ();
            for(String pliId : paymentLineItemIds) {
                plis.add(new Payment_Line_Item__c(Id = pliId, Accelerated_Payment_Plan__c = true));
            }

            update plis;
        }

        return record;
    }

    @AuraEnabled
    public static void deleteCaseIfNew(Id caseId) {
        Case caseRecord = [SELECT Id, Status FROM Case WHERE Id = :caseId LIMIT 1];

        if (caseRecord.Status == 'Draft') {
            List<Buyer__c> buyers = [SELECT Id FROM Buyer__c WHERE Case__c = :caseId];
            delete buyers;
            delete caseRecord;
        }
    }

    // Aura-enabled method to create buyers and attach document wrappers
    @AuraEnabled
    public static Map<String, Object> createBuyers(List<Buyer__c> buyers,Case caseRecord) {
        if (buyers == null || buyers.isEmpty()) {
            return null;
        }
        Map<String, Object> newMapName = new Map<String, Object>();

        caseRecord.No_of_Joint_Buyers__c = buyers.size();


        if(caseRecord.Existing_Customer_Unit__c != null){
            List<Customer_Unit__c> customerUnits = [SELECT Id, Sales_Booking__c, Sales_Booking__r.Lead__c FROM Customer_Unit__c WHERE Id = :caseRecord.Existing_Customer_Unit__c];
            if (!customerUnits.isEmpty()) {
                caseRecord.Sales_Booking__c = customerUnits[0].Sales_Booking__c;
                caseRecord.Lead__c = customerUnits[0].Sales_Booking__r.Lead__c;
            } 
         }
        Case cs = createCase(caseRecord, null, null);


        for (Buyer__c buyer : buyers) {
            buyer.Case__c = cs.Id;
        }
        insert buyers;


        newMapName.put('caseRecord', cs);
        newMapName.put('buyers', buyers);
        
        return newMapName;
    }

    @AuraEnabled(cacheable=true)
    public static List<Mandaotry_Documents_Check__mdt> fetchMetadataFldMapping() {
        return [
            SELECT MasterLabel, Type_of_Customer__c, Country_Of_Residence__c, Document_Type__c, Person_Type__c, Required__c FROM Mandaotry_Documents_Check__mdt ORDER BY Required__c ASC
        ];
    }

    @AuraEnabled
    public static List<Map<String, String>> uploadFile(String recordId, List<FileUploadWrapper> filelist) {
        List<Map<String, String>> result = new List<Map<String, String>>();
        List<ContentVersion> versionsToInsert = new List<ContentVersion>();
        
        for (FileUploadWrapper fw : filelist) {
            if (String.isBlank(fw.VersionData) || String.isBlank(fw.Title)) {
                throw new AuraHandledException('Invalid file data.');
            }

            ContentVersion cv = new ContentVersion();
            cv.Title = fw.Title;
            cv.PathOnClient = fw.PathOnClient;
            cv.PathOnClient = fw.PathOnClient;
            cv.Document_Type__c = fw.docName;
            cv.FirstPublishLocationId = recordId;
            cv.VersionData = EncodingUtil.base64Decode(fw.VersionData);
            versionsToInsert.add(cv);
        }

        insert versionsToInsert;

        // Gather inserted ContentDocumentIds
        Set<Id> contentDocIds = new Set<Id>();
        Map<Id, String> docIdToTitle = new Map<Id, String>();
        for (ContentVersion cv : [
            SELECT Id, Title, ContentDocumentId
            FROM ContentVersion
            WHERE Id IN :versionsToInsert
        ]) {
            contentDocIds.add(cv.ContentDocumentId);
            docIdToTitle.put(cv.ContentDocumentId, cv.Title);
        }

        // Check for existing links
        Set<Id> alreadyLinkedDocs = new Set<Id>();
        for (ContentDocumentLink existing : [
            SELECT ContentDocumentId 
            FROM ContentDocumentLink 
            WHERE LinkedEntityId = :recordId 
            AND ContentDocumentId IN :contentDocIds
        ]) {
            alreadyLinkedDocs.add(existing.ContentDocumentId);
        }

        // Create only new links
        List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();
        for (Id docId : contentDocIds) {
            if (!alreadyLinkedDocs.contains(docId)) {
                ContentDocumentLink cdl = new ContentDocumentLink();
                cdl.ContentDocumentId = docId;
                cdl.LinkedEntityId = recordId;
                cdl.ShareType = 'V';
                cdl.Visibility = 'AllUsers';
                linksToInsert.add(cdl);
            }
        }

        if (!linksToInsert.isEmpty()) {
            insert linksToInsert;
        }

        // Prepare result to return to client
        for (Id docId : contentDocIds) {
            result.add(new Map<String, String>{
                'Title' => docIdToTitle.get(docId),
                'docId' => docId
            });
        }

        return result;
    }
    
 	@AuraEnabled
    public static void deleteFileBK(String contentdocid, String recordid) {
        try {
            List<ContentDocument> conDocLst = new List<ContentDocument>();
    
            if (String.isBlank(contentdocid)) {
                // If contentdocid is not provided, query based on recordid
                List<ContentDocumentLink> docLinks = [
                    SELECT ContentDocumentId
                    FROM ContentDocumentLink
                    WHERE LinkedEntityId = :recordid
                ];
    
                if (!docLinks.isEmpty()) {
                    Set<Id> contentDocIds = new Set<Id>();
                    for (ContentDocumentLink cdl : docLinks) {
                        contentDocIds.add(cdl.ContentDocumentId);
                    }
    
                    // Query ContentDocuments based on the retrieved IDs
                    List<ContentDocument> contentDocs = [
                        SELECT Id
                        FROM ContentDocument
                        WHERE Id IN :contentDocIds
                    ];
    
                    conDocLst.addAll(contentDocs);
                }
    
            } else {
                // If contentdocid is provided, query and add it to the list
                // 
                if(String.isNotBlank(contentdocid)){
                     ContentDocument cd = [SELECT Id FROM ContentDocument WHERE Id = :contentdocid LIMIT 1];
                conDocLst.add(cd);
                    
                }
            }
           system.debug('conDocLst'+conDocLst);
            // Proceed with deletion if there are documents to delete
            if (!conDocLst.isEmpty()) {
                delete conDocLst;
            }
    
        } catch (Exception e) {
         throw new AuraHandledException('An Error Occured'); 
        }
    }
    public class FileUploadWrapper {
        @AuraEnabled public String Title {get; set;}
        @AuraEnabled public String PathOnClient {get; set;}
        @AuraEnabled public String VersionData {get; set;}
        @AuraEnabled public String docName {get; set;}
    }
    
    public static Customer_Unit__c getCustomerUnit(Id recId){
        Customer_Unit__c cu = [SELECT Id, Name, Building__c, Sales_Booking__c, Inventory__c, Status__c, Sellable_Area_Number_Sqft__c,Sellable_Area_Number_SQM__c,
                               Plot_No__c, Discount__c, Project__c, Project__r.Country__c, No_of_Bedrooms__c, Outstanding_Amont__c, Token_Amount_Paid_Date__c,
                               DP_Paid_Amount__c, Other_Charges__c, Parking_slot__c, Handover_Date__c, Dispute__c, Apartment_Type__c,
                               Unit_Type__c, Customer_Unit_Code__c, Mortgage__c, Account__c, Unit_Active__c, Furnitured__c, Floor_Code__c,
                               Sellable_Area_SQM__c, Plot_Area_in_Square_Meter__c, Master_Community__c, SPA_Status__c,
                               Actual_Snag_Completion_Date__c, Snag_Status__c, Snag_Submission_Date__c, EOI_Token_Amount__c, 
                               Snag_Received__c, Snag_Completion_Date__c, Agency_Name__c, Customer_Code__c, Registration_Fees_with_VAT__c, 
                               Sellable_Area_Sqft__c, Down_payment_amount__c, DLD_Fee_Number__c,Paid_Percentage__c,
                               Discount_Amount_Number__c, Net_Amount_Number__c, Other_Charges_Number__c,
                               Selling_Price_Number__c, Token_Amount_Number__c, Unit_Price_Number__c, 
                               Registration_Fees_Number__c, Token_Amount_Paid_Number__c, VAT_Rate__c, VAT_Amount__c,
                               Signed_SPA_received_from_buyer__c, Balance_to_Pay__c, Paid_Amount__c, KYC_Done_Date__c, 
                               KYC_Done__c, Doc_OK__c, Agent_Email__c, DP_Balance_to_Pay__c, Selling_price_in_words__c, Selling_Price_Inclusive_VAT__c
                               FROM Customer_Unit__c
                               where Id = :recId limit 1
                              ];
        return cu;
    }
    
    public static Sales_Booking__c getSalesBooking(Id recId){
        Sales_Booking__c sb = [SELECT Id, Name, Account_Number__c, Address__c, Address_2__c, Adminstrator__c, Agency__c, Unregistered_Agency_Name__c,
                                Agency_Type__c, Agent_Email__c, Agent_Short_Name__c, Agent_Representative__c, Agent_Type__c, Authorized_Officer__c,
                                Sales_Manager__c, Head_of_Sales__c, Approval_Level__c, Updated_Manager__c, Beneficiary_Name__c, Bulk_Deal__c, 
                                Created_by_Agent_Portal__c, Manager_Approved__c, Owner__c, Campaign_Name__c, City__c, Country__c, Country_of_Incorporation__c, 
                                Deal_Upload_Docs_Status__c, DER_No__c, First_Name__c, Document_Verification_Status__c, Last_Name__c, List_of_Units__c, 
                                Updated_HOS__c, Nationality__c, Passport_Number__c, Rejection_Reason__c, Sales_Person_Confirmation_Status__c, Token_Amount__c, 
                                Base_Price__c, Discount_Amount__c, Registration_Fees__c, Zip_Code_P_O_Box_No__c, Trade_License_Number__c, SPA_Generated__c, 
                                Deal_Status__c, Deal_Rejected_Date__c, Date_of_Incorporation__c, Deal_Submission_Date__c, Passport_Expiry_Date__c, 
                                Trade_License_Expiry_Date__c, Deal_Expired_Date_and_Time__c, Token_Acknowledgement__c, Email__c, Selling_Price__c,
                                No_of_Booked_Units__c, Shareholding__c, Time_available_until_timeout_hours__c, Mobile__c, Telephone__c, Net_Amount__c, 
                                Mode_of_Payment__c, Rejection_Status__c, Status__c, SPA_Status__c, Account__c, SPA_Verified_Date__c, Approval_Status__c, 
                                KYC_Done__c, Payment_Mode__c, Project__c, Project__r.Country__c, Sales_Type__c, AWB__c, Is_Request_For_Correction__c, Dispatch_Date__c, 
                                Delivery_Status__c, Assigned_Approver_1__c, Assigned_Approver_2__c, Downpayment_Due_Date__c, Commission_Eligibility__c, 
                                Sales_Executive_1__c, Sales_Executive_2__c, Verified__c, EOI__c, SPA_Verified__c, KYC_Done_Date__c, DP_Paid_Date__c, 
                                Exchange_Rate__c, SPA_Execution_Date__c, Legacy_Number__c, Dispatch_Type__c, Total_Booking_Amount_Number__c, 
                                Total_Token_Amount_Paid_Number__c, Currency__c, Exchange_Rate_BAM__c, Exchange_Rate_EUR__c, Exchange_Rate_USD__c, 
                                Exchange_Rate_GBP__c, ERP_ID__c, Exchange_Rate_QAR__c, Exchange_Rate_CNY__c, Other_Charges__c, Cancellation_Reason__c, 
                                Token_Amount_Paid_Date__c, SPA_Collected_By__c, Submitter_Comment__c, Sync_to_Broker_Portal__c, Project_Name__c, 
                                Account_Email__c, Response_Status__c, Courier_Name__c, Owner_Name__c, KYC_Rejected__c, KYC_Rejected_Date__c,Project__r.Operating_Unit__c,OwnerId
                                FROM Sales_Booking__c
                               where Id  = : recId limit 1
                              ];
        
        return sb;
    }
    
    @AuraEnabled
    public static DraftedBuyerDetails getDraftBuyersDetails(Id cseId){
        Case cse = [Select Id, Status, RecordType.Name, Request_Type__c, Request_Sub_Type__c, Buyer_Type__c, No_of_Joint_Buyers__c,
                    Relation_Type__c, Is_Buyer_POA__c, Is_Seller_POA__c, Court_Orders__c, Assignment_Fee__c, //SOA_Balance_Amount__c,
                    Agency__c, Unregistered_Agency_Name__c,
                    Existing_Customer_Unit__c, Existing_Customer_Unit__r.Account__c from Case where Id =:cseId limit 1];
        
        DraftedBuyerDetails obj = new DraftedBuyerDetails();
        obj.jointBuyers = new List<Buyer__c>();
        
        for(Buyer__c byr : [SELECT Id, OwnerId, Name, Buyer_Type__c, City__c, Date_of_Birth__c, Description__c, Emirates_ID__c, Email__c, 
                            First_Name__c, Mobile__c, Primary_Party__c, Party_Type__c, Ownership_Percentage__c, Sales_Booking__c, Last_Name__c,
                            Arabic_Company_Name__c, First_Name_Arabic__c, Arabic_Last_Name__c, Company__c, Country_Code__c, Nationality__c, Country_of_Residence__c, UAE_Residence__c, Passport_Number__c, 
                            Visa_Number__c, Passport_Expiry_Date__c, Emirates_ID_Expiry_Date__c, Visa_Expiry_Date__c, Lead__c, Buyer_Number__c,
                            Passport_Issue_Date__c, Passport_Issue_Place__c, Trade_License_Expiry_Date__c, Trade_License_Number__c,
                            National_ID__c, National_Expiry_Date__c, Channel__c, Country_of_Registration__c, Remarks__c
                            , Company_Registration_Date__c, Company_Registration_Place__c, Address_Line_1__c, Address_Line_2__c,
                            Platform_Source__c, Medium__c, Agency__c, Arabic_Broker_Name__c, Verified__c, Title__c, Buyer_Code__c, 
                            Postal_Code__c, KYC_Approval_Status__c, Account__c, Risk_Category__c, AML_Check__c, World_Check__c, Case__c,
                            Action_Type__c, In_Process__c, Secondary_Email__c, Alternate_Mobile_Number__c, Authorized_Person_Name__c, Authorized_Person_Designation__c,
                            (Select Id, Document_Type__c, View_Document__c, File_URL__c, FileExtension__c from Documents__r)
                            FROM Buyer__c 
                            where Case__c =:cse.Id]){
                                
                                if(byr.Primary_Party__c){
                                    obj.primaryBuyer = byr;
                                }else{
                                    obj.jointBuyers.add(byr);
                                }
                                
            
        }
        
        obj.caseDocuments = [Select Id, Document_Type__c, View_Document__c, File_URL__c, FileExtension__c from Document__c where Case__c = :cse.Id];
        
        for(Document__c doc : [Select Id, Document_Type__c, View_Document__c, File_URL__c, FileExtension__c from Document__c where Case__c = :cse.Id AND  (Document_Type__c ='Buyer POA Certificate'
                               OR  Document_Type__c ='Seller POA Certificate')
                              ]){
                                  if(doc.Document_Type__c == 'Buyer POA Certificate'){
									obj.buyerPOA = doc;                                      
                                  }
                                   if(doc.Document_Type__c == 'Seller POA Certificate'){
                                      obj.sellerPOA = doc;
                                  }
            
        }
        
        
        return obj;
    }
    

    public class DraftedBuyerDetails{
        @AuraEnabled
        public Buyer__c primaryBuyer {get; set;}
        
        @AuraEnabled
        public List<Buyer__c> jointBuyers {get; set;}
        
        @AuraEnabled
        public List<Document__c> caseDocuments {get; set;}
        
        @AuraEnabled
        public Document__c buyerPOA {get; set;}
        
        @AuraEnabled
        public Document__c sellerPOA {get; set;}
        
    }
    
    public class PicklistFieldDetails{
        @AuraEnabled
        public String fieldLabel;
        @AuraEnabled
        public List<pickListValueSet> picklistValueSet= new List<pickListValueSet>();
        
        public PicklistFieldDetails(String fieldLabel){
            this.fieldLabel = fieldLabel;
        } 
    }
    
    public class pickListValueSet{
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String value;
        
        public pickListValueSet(String label, String value){
            this.label = label;
            this.value = value;
        }
    }
    
    public class BuyersDetails{
        
        @AuraEnabled
        public List<Buyer__c> lstJointBuyer;
        
        @AuraEnabled
        public Buyer__c primaryBuyer;
        
        @AuraEnabled
        public Sales_Booking__c sb;
        
        @AuraEnabled
        public Id caseId;
        
        @AuraEnabled
        public String success;
    }
    
    public class SRInfo{
        @AuraEnabled
        public String cseId {get; set;}
        
        @AuraEnabled
        public String buyerType {get; set;}
        
        @AuraEnabled
        public String requestType {get; set;}
        
        @AuraEnabled
        public String suRequestType {get; set;}
        
        @AuraEnabled
        public String relation {get; set;}
        
        @AuraEnabled
        public Id customerUnitId {get; set;}
        
        @AuraEnabled
        public String caseRecordType {get; set;}
        
        @AuraEnabled
        public List<String> buyerPOA {get; set;}
        
        @AuraEnabled
        public List<String> sellerPOA {get; set;}
        
        @AuraEnabled
        public String untrackedAgency {get; set;}
        
        @AuraEnabled
        public String agencyId {get; set;}
        
        @AuraEnabled
        public Integer jointBuyersCount {get; set;}
        
        @AuraEnabled
        public Boolean isBuyerPOA {get; set;}
        
        @AuraEnabled
        public Boolean isSellerPOA {get; set;}
        
        @AuraEnabled
        public Boolean courtOrders {get; set;}
        
        @AuraEnabled
        public Boolean agencyAvailable {get; set;}
        
        @AuraEnabled
        public String caseStatus {get; set;} 
        
        @AuraEnabled
        public Decimal assignmentFee {get; set;}
        
        @AuraEnabled
        public Decimal balanceToPay {get; set;}
        
        @AuraEnabled
        public List<String> additinalDocs {get; set;}
        
        @AuraEnabled
        public Boolean assignmentFeeWaveOff {get; set;}

        @AuraEnabled
        public Boolean buyerTypeCountryOfResidence {get; set;}
        
    }
    
    public class BuyerWrapper{
        @AuraEnabled
        public Buyer__c buyer {get; set;}
        
        @AuraEnabled
        public account acc {get; set;}
        
        @AuraEnabled
        public List<DocList> docList {get; set;}
    }
    
    public class DocList{
        @AuraEnabled 
        public String docId {get; set;}
        @AuraEnabled 
        public String docFileName {get; set;}
        @AuraEnabled 
        public String docName {get; set;}
        @AuraEnabled 
        public String documentId {get; set;}
        
    }
    
}