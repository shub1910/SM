public class ConvertPDCToCDCController{
    
    public static List<String> excludePrintPDCStatusList = AppSetting__mdt.getInstance('PDC_ACK_Excluded_Statuses').Long_Text_Area_Value__c.split(',');
    
    @AuraEnabled
    public static List<PDC__c> getPDCsDueTodayOrPast(){
        system.debug('inside getPdc');
        return [
            SELECT Id,
            Name,
            Cheque_Date__c,
            Bank_Name__c,
            Cheque_Amount__c,
            Customer_Unit__c,
            Customer_Unit__r.Name
            FROM PDC__c
            WHERE Cheque_Date__c <= TODAY AND Converted_to_CDC__c = false];
    }
    @AuraEnabled
    public static void convertToCDC(List<Id> pdcIds){
        List<PDC__c> pdcsToUpdate = [SELECT Id,
                                     Converted_to_CDC__c,
                                     Converted_Date__c,
                                     Receipt__c
                                     FROM PDC__c
                                     WHERE Id IN :pdcIds];
        System.debug('PDCs to update: ' + pdcsToUpdate);
        Map<Id, Receipt__c> receiptsToUpdateMap = new Map<Id, Receipt__c>();  
        if (!pdcsToUpdate.isEmpty()){
            for (PDC__c pdc : pdcsToUpdate){
                pdc.Converted_to_CDC__c = true;
                pdc.Converted_Date__c = System.today(); 
                if (pdc.Receipt__c != null){
                    if (!receiptsToUpdateMap.containsKey(pdc.Receipt__c)){
                        receiptsToUpdateMap.put(pdc.Receipt__c, new Receipt__c(
                            Id = pdc.Receipt__c,
                            Cheque_Type__c = 'CDC'
                        ));
                    }
                }
            }
        }
        if (!pdcsToUpdate.isEmpty()){
            update pdcsToUpdate;
        }
        if (!receiptsToUpdateMap.isEmpty()){
            update receiptsToUpdateMap.values();
        }
        System.debug('Receipts to update: ' + receiptsToUpdateMap.values());
    }
    
    @AuraEnabled
    public static List<PDC__c> getFilteredPDCRecords(Filter obj){
        System.debug('Filter obj '+obj);
        String query = 'SELECT Id, Name,PDC_QR_Print_Batch__c, Cheque_Date__c, Bank_Name__c, Cheque_Amount__c, Customer_Unit__c, Customer_Unit__r.Name,Customer_Unit__r.Project__c, Receipt__c, Receipt__r.Name, Inventory_cheque_status__c, PDC_Receipt_status_mapping__c, Receipt_Method_Name__c, Cheque__c, Remarks__c,Customer_Unit__r.Sales_Booking__c,Customer_Unit__r.Sales_Booking__r.Name FROM PDC__c';
        List<String> conditions = new List<String>();
        Boolean bothDate =false;
        if (obj.cuId != null) {
            Id cuId = obj.cuId;
            conditions.add('Customer_Unit__c = :cuId');
        }
        if (obj.recMethodId != null) {
            Id recMethodId = obj.recMethodId;
            Receipt_Method__c recMethodSelected = [SELECT Id, Name, Receipt_Method_ID__c  FROM Receipt_Method__c WHERE Id =: recMethodId];
            System.debug('recMethodSelected'+recMethodSelected);
            String  selectedReceiptMethodId = recMethodSelected.Receipt_Method_ID__c;
            conditions.add('Receipt__r.Receipt_Method_Id__c = :selectedReceiptMethodId');
        }
        if (obj.custName != null) {
            String custName = obj.custName;
            String searchTerm = '%'+custName+'%';
            conditions.add('Receipt__r.Customer_Name__c LIKE : searchTerm ');
        }
        if (obj.fromDate != null && obj.toDate != null) {
            Date frmdt = Date.valueOf(obj.fromDate);
            Date todt = Date.valueOf(obj.toDate);
            conditions.add('Cheque_Date__c >= :frmdt AND Cheque_Date__c <= :todt');
            bothDate =true;
        } else if (obj.fromDate != null && !bothDate) {
            Date fromdat = Date.valueOf(obj.fromDate);
            conditions.add('Cheque_Date__c >= :fromdat');
        } else if (obj.toDate != null && !bothDate) {
            Date todat = Date.valueOf(obj.toDate);
            conditions.add('Cheque_Date__c <= :todat');
        }
        if (obj.status != null) {
            String status = obj.status;
            conditions.add('Inventory_cheque_status__c = :status');
        }
        if(obj.batchNo != null && obj.batchNo != '') {
            String batchNo = '%' + obj.batchNo + '%';
            conditions.add('PDC_QR_Print_Batch__c LIKE :batchNo');
        }
        // conditions.add(' Converted_to_CDC__c = false '); //commented by teja
        
        if(obj.chequeNo != null) {
            String chequeNo = obj.chequeNo;
            conditions.add('Cheque__c = :chequeNo');
        }

        if(obj.projectId != null) {
            Id projectId = obj.projectId;
            conditions.add('Customer_Unit__r.Project__c = :projectId');
        }
        if(obj.sbId != null) {
            Id sbId = obj.sbId;
            conditions.add('Customer_Unit__r.Sales_Booking__c = :sbId');
        }

        if (!conditions.isEmpty()) {
            query += ' WHERE ' + String.join(conditions, ' AND ');
        }
        query += ' ORDER BY createdDate DESC LIMIT 500';
        System.debug('query: ' + query);
        System.debug('query:1 ' + Database.query(query).size());
        return Database.query(query);
    }
    
    @AuraEnabled(cacheable=true)
    public static List <customValueWrapper> pickListValueDynamically(string customObjInfo, string selectPicklistApi) {
        System.debug('customObjInfo: ' + customObjInfo);
        System.debug('selectPicklistApi: ' + selectPicklistApi);  
        Schema.DescribeSObjectResult objDescribe = PDC__C.getSObjectType().getDescribe();     
        map < String, Schema.SObjectField > customFieldMap = objDescribe.fields.getMap();    
        list < Schema.PicklistEntry > custPickValues = customFieldMap.get(selectPicklistApi).getDescribe().getPickListValues();
        System.debug('custPickValues: ' + custPickValues);
        list < customValueWrapper > customObjWrapper = new list < customValueWrapper > ();
        for (Schema.PicklistEntry myCustPick: custPickValues) {
            customValueWrapper selectOptionValueWrapper = new customValueWrapper();
            selectOptionValueWrapper.custFldlabel = myCustPick.getLabel();
            selectOptionValueWrapper.custFldvalue = myCustPick.getValue();
            customObjWrapper.add(selectOptionValueWrapper);
        }
        System.debug('customObjWrapper: ' + customObjWrapper);
        return customObjWrapper;
        
    }
    
    @AuraEnabled(cacheable=true)
    public static ReceiptMethodsWrapper getReceiptMethods(String projectId) {
        ReceiptMethodsWrapper rmsw = new ReceiptMethodsWrapper();
        List<Receipt_Method__c> escrowList=new List<Receipt_Method__c>();
        List<Receipt_Method__c> corporateList=new List<Receipt_Method__c>();
        List<Receipt_Method__c> receiptmethodsList=[SELECT Id,Name,Project__c,BankAccount__r.Account_Type__c,Mode_Of_Payment__c FROM Receipt_Method__c 
                                                    where (BankAccount__r.Account_Type__c 
                                                    like '%Corporate%' or BankAccount__r.Account_Type__c like '%Current%' or  BankAccount__r.Account_Type__c like '%Escrow%') and Mode_Of_Payment__c ='Check'];
        for(Receipt_Method__c rm:receiptmethodsList){
            if(rm.Project__c == projectId){
                escrowList.add(rm);
            }else if(rm.Project__c == null || rm.Project__c == projectId ){
                corporateList.add(rm);
            }
        }
        rmsw.escrowReceiptMethods = (!escrowList.isEmpty()) ? escrowList : new List<Receipt_Method__c>();
        rmsw.corporateReceiptMethods = (!corporateList.isEmpty()) ? corporateList : new List<Receipt_Method__c>();
        return rmsw;
    }
    //Added by vikas
    @AuraEnabled
        public static List<String> getBatchNumbersBySalesBooking(Id sbId) {
            List<String> batchNumbers = new List<String>();
            for (PDC__c pdc : [SELECT PDC_QR_Print_Batch__c 
                            FROM PDC__c 
                            WHERE Customer_Unit__r.Sales_Booking__c = :sbId 
                            AND PDC_QR_Print_Batch__c != null]) {
                if (!batchNumbers.contains(pdc.PDC_QR_Print_Batch__c)) {
                    batchNumbers.add(pdc.PDC_QR_Print_Batch__c);
                }
            }
            return batchNumbers;
        }


   @AuraEnabled
    public static List<Id> getPdcIdsByBatch(String batchNumber, Id sbId) {
        List<Id> ids = new List<Id>();
        for (PDC__c pdc : [SELECT Id FROM PDC__c 
                        WHERE PDC_QR_Print_Batch__c = :batchNumber 
                        AND Customer_Unit__r.Sales_Booking__c = :sbId
                        AND Inventory_cheque_status__c NOT IN: excludePrintPDCStatusList]) {
            ids.add(pdc.Id);
        }
        return ids;
    }
        //Vikas change End
    @AuraEnabled
    public static void saveUpdatedPDCs(List<UpdatedPDCWrapper> pdcsReceivedToUpdate){
        System.debug('pdcsReceivedToUpdate: ' + pdcsReceivedToUpdate);
        List<PDC__c> pdcsToUpdate = new List<PDC__c>();
        
        if(!pdcsReceivedToUpdate.isEmpty()){
            Map<Id, UpdatedPDCWrapper> pdcIdToPDCWrap = new Map<Id, UpdatedPDCWrapper>();
            for (UpdatedPDCWrapper pdcWrap : pdcsReceivedToUpdate){
                
                system.debug('**pdcWrap.PDCReceiptStatusMapping: '+pdcWrap.PDCReceiptStatusMapping);  
                system.debug('**pdcWrap.inventoryStatus: '+pdcWrap.inventoryStatus);  
                
                Integer seperatetorIndex = pdcWrap.PDCReceiptStatusMapping.indexOf('-');
                Integer endIndex = pdcWrap.PDCReceiptStatusMapping.length();
                
                if(pdcWrap.PDCReceiptStatusMapping != pdcWrap.inventoryStatus){
                    
                    pdcIdToPDCWrap.put(pdcWrap.pdcId, pdcWrap);
                    
                    //PDC fields
                    PDC__c pdc = new PDC__c();
                    pdc.Id = pdcWrap.pdcId;
                    pdc.Inventory_cheque_status__c = pdcWrap.inventoryStatus;
                    pdc.Remarks__c = pdcWrap.remarks;
                    
                    if(pdcWrap.inventoryStatus == 'Bounced' || pdcWrap.inventoryStatus == 'Cleared and Bounced'){
                        pdc.Bounce_Reason__c = pdcWrap.bounceReason;
                        pdc.Bounce_Reason_Other__c = pdcWrap.OtherbounceReason;
                        if(String.isBlank(pdcWrap.remarks)){
                        pdc.Remarks__c  = pdcWrap.bounceReason!='Others'?pdcWrap.bounceReason: pdcWrap.OtherbounceReason;
                        } else {
                            pdc.Remarks__c = pdcWrap.remarks;
                        }
                        
                    }else if(pdcWrap.inventoryStatus == 'Cleared and Posted'){
                        pdc.Converted_to_CDC__c = true;
                        pdc.Converted_Date__c = System.today();
                        
                    }else if(pdc.Inventory_cheque_status__c == 'Deposited'){
                        pdc.Deposit_Date__c = Date.valueOf(pdcWrap.depositeDate);
                    }
                    
                    pdcsToUpdate.add(pdc);
                }
            }           
            if (!pdcsToUpdate.isEmpty()) {
                update pdcsToUpdate;
                List<PDC__c> pdcRecordsAvailable = [SELECT Id, Converted_to_CDC__c, Converted_Date__c, Receipt__c,Receipt__r.Unidentified__c, Inventory_cheque_status__c, PDC_Receipt_status_mapping__c, Remarks__c
                                                    FROM PDC__c WHERE Id IN :pdcIdToPDCWrap.keySet()];
                System.debug('pdcRecordsAvailable: ' + pdcRecordsAvailable);
                
                Map<Id, Receipt__c> receiptsToUpdateMap = new Map<Id, Receipt__c>();
                if (!pdcRecordsAvailable.isEmpty()){
                    for (PDC__c pdc : pdcRecordsAvailable){
                        
                        UpdatedPDCWrapper pdcWrap = pdcIdToPDCWrap.get(pdc.Id);
                        
                        //PDC-Receipt status mapping
                        Integer seperatetorIndex = pdc.PDC_Receipt_status_mapping__c.indexOf('-');
                        Integer endIndex = pdc.PDC_Receipt_status_mapping__c.length();
                        string OracleReceiptStatus = pdc.PDC_Receipt_status_mapping__c.substring(seperatetorIndex+1, endIndex);
                        system.debug('**OracleReceiptStatus: '+OracleReceiptStatus);                        
                        system.debug('pdc: '+pdc);
                        system.debug('pdcWrap: '+pdcWrap);                    
                        system.debug('***inside if pdcWrap: '+pdcWrap);
                        
                        //Receipt fields
                        if (pdc.Receipt__c != null){
                            
                            if (!receiptsToUpdateMap.containsKey(pdc.Receipt__c)){
                                
                                Receipt__c receiptObj = new Receipt__c();
                                receiptObj.Id = pdc.Receipt__c;  
                                receiptObj.Oracle_Receipt_Status__c = OracleReceiptStatus;
                                receiptObj.Remarks__c=pdc.Remarks__c;
                                
                                //Conditional Receipt fields
                                if(OracleReceiptStatus == 'CLEARED')
                                {
                                    receiptObj.Sync_Receipt_to_Oracle__c = true;
                                    //receiptObj.GL_Date__c=System.Today();
                                    receiptObj.Cheque_Type__c='CDC';
                                    receiptObj.Oracle_Receipt_Clear_Date__c=System.today();
                                }                      
                                
                                if(OracleReceiptStatus == 'CANCELLED'){ }
                                if(OracleReceiptStatus == 'BOUNCED') { 
                                      receiptObj.Remarks__c = pdcWrap.bounceReason!='Others'?pdcWrap.bounceReason: pdcWrap.OtherbounceReason;
                                }
                                if(OracleReceiptStatus == 'REVERSED') { 
                                  receiptObj.Sync_Receipt_Reversal_to_Oracle__c=true;
                                    receiptObj.Reversal_Date__c = System.Today();
                                    receiptObj.Reversal_GL_Date__c = System.Today();
                                    receiptObj.Is_Receipt_Reversed__c = true;
                                    receiptObj.Reason_For_Revesal__c = pdcWrap.bounceReason!='Others'?pdcWrap.bounceReason: pdcWrap.OtherbounceReason;
                                }
                                
                                if(pdc.Inventory_cheque_status__c == 'Cleared and Posted'){

                                    receiptObj.Approval_Status__c = 'Auto Approved';
                                    if(pdc.receipt__r.Unidentified__c){
                                        receiptObj.GL_Date_Unidentified__c = pdcWrap.selectedGlDate;
                                    }
                                    else{
                                        receiptObj.GL_Date__c = pdcWrap.selectedGlDate;
                                    }
                                    receiptObj.Receipt_Date__c = pdcWrap.selectedGlDate;
 
                                }
                                
                                if(pdc.Inventory_cheque_status__c == 'Deposited'){
                                    receiptObj.Receipt_Method_Name__c=pdcWrap.receiptMethodName;
                                    receiptObj.Receipt_Method_ID__c= pdcWrap.receiptMethodId;
                                    receiptObj.Receipt_Method__c= pdcWrap.receiptMethodId;
                                    receiptObj.Cheque_Deposit_Date__c = Date.valueOf(pdcWrap.depositeDate);
                                }
                                
                                receiptsToUpdateMap.put(receiptObj.Id, receiptObj);
                            }
                        }                        
                    }
                }
                System.debug('Receipts to update: ' + receiptsToUpdateMap.values());
                if (!receiptsToUpdateMap.isEmpty()){
                    update receiptsToUpdateMap.values();
                }
            }
        }        
    }
    
    @AuraEnabled
    public static Id getUnitName(String salesBookingId) { 
        List<Customer_Unit__c> custUnits = [SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__c =: salesBookingId LIMIT 1];
        
        if(!custUnits.isEmpty()) {
            system.debug('cus id' + custUnits[0].Id);
            return custUnits[0].Id;
        } else {
            return null;
        }        
    }
    
    // wrapper class 
    public class customValueWrapper {
        @auraEnabled public string custFldlabel {get;set;}
        @auraEnabled public string custFldvalue {get;set;}
    }
    public class ReceiptMethodsWrapper {
        @auraEnabled public List<Receipt_Method__c> escrowReceiptMethods {get;set;}
        @auraEnabled public List<Receipt_Method__c> corporateReceiptMethods {get;set;}
    }
    
    public class UpdatedPDCWrapper {
        @auraEnabled public string pdcId {get;set;}
        @auraEnabled public string inventoryStatus {get;set;}
        @auraEnabled public string PDCReceiptStatusMapping {get;set;}
        @auraEnabled public string remarks {get;set;}
        @auraEnabled public string bounceReason {get;set;}
        @auraEnabled public string OtherbounceReason {get;set;}
        @auraEnabled public string receiptMethodId {get;set;}
        @auraEnabled public string receiptMethodName {get;set;}
        @auraEnabled public Date depositeDate {get;set;}
        @auraEnabled public Date selectedGlDate {get;set;}
        //@auraEnabled public Date glDate {get;set;}
    }    
    
    public class Filter{
        @AuraEnabled
        public Id cuId {get;set;}
        @AuraEnabled
        public String fromDate {get;set;}
        @AuraEnabled
        public String toDate{get;set;}
        @AuraEnabled
        public String status{get;set;}
        @AuraEnabled
        public Id recMethodId {get;set;}
        @AuraEnabled
        public String custName{get;set;}
        @AuraEnabled
        public String chequeNo{get;set;}
        @AuraEnabled
        public String projectId{get;set;}
        @AuraEnabled
        public Id sbId {get;set;}
        @AuraEnabled
        public String batchNo {get;set;}
    }
}