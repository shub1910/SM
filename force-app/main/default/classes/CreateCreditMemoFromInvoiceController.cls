public without sharing class CreateCreditMemoFromInvoiceController {
   
    @AuraEnabled
    public static List<InvoiceLineItemWrapper> getInvoiceLineItemByInvoiceId(String InvoiceId){
        System.debug('InvoiceId: '+InvoiceId);
        List<InvoiceLineItemWrapper> InvoiceLineItemWrapperList = new List<InvoiceLineItemWrapper>();
        if(String.isNotBlank(InvoiceId)){
            for(Invoice_Item__c invLine : [SELECT Id, Name, Due_Amount_Number__c, Description__c,
                                                    Invoice__r.Customer_Unit__r.Project__c,
                                                    Invoice__r.Customer_Unit__r.Project__r.Project_Currency__c,
                                                    Invoice__c,Invoice__r.Name, BalanceToPay__c, Item_Type__c,
                                                    Status__c, Invoice__r.Invoice_Due_Date__c,VAT_Amount__c,
                                                    Paid_Amount__c, VAT__c, Total_Due_Amount_inclusive_vat__c, Adjust_Amount__c
                                            FROM Invoice_Item__c
                                            WHERE Invoice__c =:Id.valueOf(InvoiceId)]) {
                System.debug('inside If');
                InvoiceLineItemWrapperList.add(new InvoiceLineItemWrapper(invLine));
                System.debug('inside Ifafter '+InvoiceLineItemWrapperList);
            }
        }
       
        return InvoiceLineItemWrapperList;
    }
 
    @AuraEnabled
    public static string createCreditMemo(String InvoiceId, List<resInvoiceListWrapper> InvData, Decimal TotalAmt, String invoiceLineItemWithTransactionType){ //, List<InvoiceLineItemWrapper> invoiceLineItemWithTransactionType
        try {
            System.debug('Adjust Amount'+InvData);
            System.debug('invoiceLineItemWithTransactionType'+invoiceLineItemWithTransactionType);
            List<InvoiceLineItemWrapper> invoiceLineItemWithTransactionTypeList = (List<InvoiceLineItemWrapper>)Json.deserialize(invoiceLineItemWithTransactionType, List<InvoiceLineItemWrapper>.class);
            System.debug('invoiceLineItemWithTransactionTypeList'+invoiceLineItemWithTransactionTypeList);
            List<Invoice_Item__c> invItemListToUpdate = new List<Invoice_Item__c>();
 
            Map<Id, Decimal> invItemIdVsAdjustAmountMap = new Map<Id, Decimal>();
            for(resInvoiceListWrapper invLine : InvData){
                invItemIdVsAdjustAmountMap.put(invLine.itemId, invLine.adjAmount);
            }
            Decimal vat = 0;
            Map<Id, Invoice_Item__c> invItemIdVsInvzItemMap = new Map<Id, Invoice_Item__c>();
            if(invItemIdVsAdjustAmountMap.size() > 0){
                List<Invoice_Item__c> invLineItemList = [SELECT Id, Adjust_Amount__c,VAT__c, Item_Type__c FROM Invoice_Item__c WHERE Id IN: invItemIdVsAdjustAmountMap.keySet()];
                vat = invLineItemList[0].VAT__c != null ? invLineItemList[0].VAT__c : 0;
                for(Invoice_Item__c invLine : invLineItemList){
                    invLine.Adjust_Amount__c = (invLine.Adjust_Amount__c != null) ? invLine.Adjust_Amount__c + invItemIdVsAdjustAmountMap.get(invLine.Id) : invItemIdVsAdjustAmountMap.get(invLine.Id);
                    invItemListToUpdate.add(invLine);
                    invItemIdVsInvzItemMap.put(invLine.Id, invLine);
                  }
            }
           
            Invoice__c invoiceRecord = [SELECT Id, Adjusted__c, Currency__c, Customer_Unit__c, VAT_Amount__c, Customer_Unit__r.Project__r.Project_Currency__c,Invoice_Item_type__c FROM Invoice__c WHERE Id=:InvoiceId];
 
            system.debug('nvoiceRecord.Customer_Unit__c>>'+invoiceRecord.Customer_Unit__c);
           
            CreditMemoRequestWrapper objWrapper = new CreditMemoRequestWrapper();
            objWrapper.invoiceRecordId = invoiceRecord.Id;
            objWrapper.invoiceItemIdToAmountMap = invItemIdVsAdjustAmountMap;
            objWrapper.totalAmount = TotalAmt;
           
            List<Credit_Memo__c> creditMemoList = createCreditMemoAndItem(new List<CreditMemoRequestWrapper>{objWrapper});
            if(creditMemoList  != null && creditMemoList.size() > 0){
                //CreditMemoTriggerHelper.populateCMHeaderFromItems(new Set<Id>{creditMemo.Id});
                if(invItemListToUpdate.size() > 0){
                    update invItemListToUpdate;
                }
               
                if(invoiceRecord.Adjusted__c == false){
                    invoiceRecord.Adjusted__c = true;
                    update invoiceRecord;
                }
                return String.valueOf(creditMemoList[0].Id);
            } else {
                return 'Error';
            }
           
           
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
   
    public static Id fetchRecordTypeId(String sObjectApiName, String devName) {
        return [SELECT Id FROM RecordType WHERE SObjectType = :sObjectApiName AND DeveloperName = :devName LIMIT 1 ].Id;
    }
 
     @AuraEnabled(cacheable=true)
    public static List<Transaction_Type__c> getTransactionTypes(String projectId) {
       
        return [SELECT Id, Name, Project__c, Project__r.Name, VAT_Code__c, VAT_Rate__c,
                AR_CM_Transaction_Type_Name__c,SF_Transaction_Type_Name__c, Project__r.Project_Currency__c, AR_Transaction_Type_Name__c, Usage_Type__c  
                FROM Transaction_Type__c
                WHERE Project__c =: projectId
                AND Transaction_Category__c = 'Credit Note'
                AND Credit_Memo_type__c = 'Adjustable'
                ORDER By SF_Transaction_Type_Name__c
                ASC];
    }
   
    @AuraEnabled
    public static Transaction_Type__c getTransactionTypeDetails(String transactionTypeId) {
        return [SELECT Id, Name, Project__c, Project__r.Name, VAT_Code__c, VAT_Rate__c, SF_Transaction_Type_Name__c,
                AR_CM_Transaction_Type_Name__c, Project__r.Project_Currency__c, AR_Transaction_Type_Name__c
                FROM Transaction_Type__c
                WHERE Id = :transactionTypeId
                LIMIT 1];
    }
 
    public class InvoiceLineItemWrapper{
        @AuraEnabled public String invoiceItemId;
        @AuraEnabled public String invoiceName;
        @AuraEnabled public String invoiceItemName;
        @AuraEnabled public Decimal adjustAmount;
        @AuraEnabled public Date paymentDate;
        @AuraEnabled public String itemType;
        @AuraEnabled public String description;
        @AuraEnabled public String status;
        @AuraEnabled public String projCurrency;
        @AuraEnabled public String projectId;
        @AuraEnabled public String selectedTransactionType;
        @AuraEnabled public String selectedTransactionTypeId;
 
        @AuraEnabled public Decimal dueAmount;
        @AuraEnabled public Decimal vatPercent;
        @AuraEnabled public Decimal totalDueAmount;
        @AuraEnabled public Decimal paidAmount;
        @AuraEnabled public Decimal balanceToPay;
        @AuraEnabled public Decimal adjustedAmount;
 
 
        public InvoiceLineItemWrapper(){}
 
        public InvoiceLineItemWrapper(Invoice_Item__c item){
            this.invoiceItemId = item.Id;
            this.invoiceItemName = item.Name;
            //this.dueAmount = item.BalanceToPay__c;
            this.status = item.Status__c;
            this.invoiceName = item.Invoice__r.Name;
            this.itemType = item.Item_Type__c;
            this.description = item.Description__c;
            this.paymentDate = item.Invoice__r.Invoice_Due_Date__c;
            this.projCurrency = item.Invoice__r.Customer_Unit__r.Project__r.Project_Currency__c;
            this.projectId = item.Invoice__r.Customer_Unit__r.Project__c;
            this.selectedTransactionType = item.Item_Type__c;
 
            this.dueAmount = item.Due_Amount_Number__c;
            this.vatPercent = item.VAT__c;
            this.totalDueAmount = item.Total_Due_Amount_inclusive_vat__c;
            this.paidAmount = item.Paid_Amount__c;
            this.balanceToPay = item.BalanceToPay__c;
            this.adjustedAmount = item.Adjust_Amount__c;
        }
    }
   
    public static List<Credit_Memo__c> createCreditMemoAndItem(List<CreditMemoRequestWrapper> requests) {
        if(requests == null || requests.isEmpty()) {
            throw new AuraHandledException('Request list cannot be empty.');
        }
 
        Set<Id> invoiceIds = new Set<Id>();
        Set<Id> invoiceItemIds = new Set<Id>();
 
        for(CreditMemoRequestWrapper req : requests) {
            if(req == null || req.invoiceRecordId== null) {
                throw new AuraHandledException('Invoice record is required for all requests.');
            }
 
            if(req.invoiceItemIdToAmountMap == null || req.invoiceItemIdToAmountMap.isEmpty()) {
                throw new AuraHandledException('Invoice item amount map cannot be empty.');
            }
 
            invoiceIds.add(req.invoiceRecordId);
            invoiceItemIds.addAll(req.invoiceItemIdToAmountMap.keySet());
        }
 
        Map<Id, Invoice__c> invoiceMap = new Map<Id, Invoice__c>([
            SELECT Id, Currency__c, Customer_Unit__c, Invoice_Item_type__c, Adjusted__c
            FROM Invoice__c
            WHERE Id IN :invoiceIds
        ]);
 
        Map<Id, Invoice_Item__c> invoiceItemMap = new Map<Id, Invoice_Item__c>([
            SELECT Id, VAT__c, Item_Type__c, Adjust_Amount__c, Paid_Amount__c, BalanceToPay__c
            FROM Invoice_Item__c
            WHERE Id IN :invoiceItemIds
        ]);
 
        String recordTypeId = Schema.SObjectType.Credit_Memo__c
            .getRecordTypeInfosByName()
            .get('Adjustable')
            .getRecordTypeId();
 
        List<Credit_Memo__c> cmToInsert = new List<Credit_Memo__c>();
        List<CreditMemoRequestWrapper> validRequests = new List<CreditMemoRequestWrapper>();
 
        for(CreditMemoRequestWrapper req : requests) {
            Invoice__c invoiceRecord = invoiceMap.get(req.invoiceRecordId);
 
            if(invoiceRecord == null) {
                throw new AuraHandledException('Invoice not found: ' + req.invoiceRecordId);
            }
 
            Decimal headerVat = 0;
            for(Id invoiceItemId : req.invoiceItemIdToAmountMap.keySet()) {
                Invoice_Item__c item = invoiceItemMap.get(invoiceItemId);
                if(item != null && item.VAT__c != null) {
                    headerVat = item.VAT__c;
                    break;
                }
            }
 
            Credit_Memo__c cm = new Credit_Memo__c();
            cm.RecordTypeId = recordTypeId;
            cm.Invoice__c = invoiceRecord.Id;
            cm.Currency__c = invoiceRecord.Currency__c;
            cm.Customer_Unit__c = invoiceRecord.Customer_Unit__c;
            cm.Credit_Memo_Type__c = invoiceRecord.Invoice_Item_type__c;
            cm.VAT__c = headerVat;
            cm.Credit_Memo_Date__c = System.today();
            cm.GL_Date__c = System.today();
            cm.Synch_Credit_Memo_to_Oracle__c = true;
 
            if(req.totalAmount!= null) {
                cm.Applied_Amount_Number__c = req.totalAmount;
                cm.Credit_Amount_Number__c = getNetAmount(req.totalAmount, headerVat);
            }
 
            cmToInsert.add(cm);
            validRequests.add(req);
        }
 
        insert cmToInsert;
 
        List<Credit_Memo_Item__c> cmiToInsert = new List<Credit_Memo_Item__c>();
        Set<Id> creditMemoIds = new Set<Id>();
 
        for(Integer i = 0; i < validRequests.size(); i++) {
            CreditMemoRequestWrapper req = validRequests[i];
            Credit_Memo__c insertedCm = cmToInsert[i];
            creditMemoIds.add(insertedCm.Id);
 
            for(Id invoiceItemId : req.invoiceItemIdToAmountMap.keySet()) {
                Invoice_Item__c item = invoiceItemMap.get(invoiceItemId);
                if(item == null) {
                    continue;
                }
 
                Decimal grossAmount = req.invoiceItemIdToAmountMap.get(invoiceItemId) == null
                    ? 0
                    : req.invoiceItemIdToAmountMap.get(invoiceItemId);
                Decimal vat = item.VAT__c == null ? 0 : item.VAT__c;
 
                Credit_Memo_Item__c cmi = new Credit_Memo_Item__c();
                cmi.Credit_Memo__c = insertedCm.Id;
                cmi.VAT__c = vat;
                cmi.Item_Type__c = item.Item_Type__c;
                cmi.Amount__c = getNetAmount(grossAmount, vat);
                cmi.Invoice_Item__c = invoiceItemId;
                cmiToInsert.add(cmi);
            }
        }
 
        Set<Id> cmiIds = new Set<Id>();
 
        if(!cmiToInsert.isEmpty()) {
            insert cmiToInsert;
 
            for(Credit_Memo_Item__c cmi : cmiToInsert) {
                if(cmi.Id != null) {
                    cmiIds.add(cmi.Id);
                }
            }
        }
 
        if(!cmiIds.isEmpty()) {
            CreditMemoTriggerHelper.populateTransactionTypeOnCMItems(cmiIds);
        }
 
        if(!creditMemoIds.isEmpty()) {
            CreditMemoTriggerHelper.populateCMHeaderFromItems(creditMemoIds);
        }
 
        return cmToInsert;
    }
 
    public static Decimal getNetAmount(Decimal grossAmount, Decimal vat) {
        Decimal safeGross = grossAmount == null ? 0 : grossAmount;
        Decimal safeVat = vat == null ? 0 : vat;
        return (100 * safeGross) / (safeVat + 100);
    }
   
    public class resInvoiceListWrapper{
        @AuraEnabled public String itemId{ get;set; }
        @AuraEnabled public Decimal adjAmount{ get;set; }
    }
   
    public class CreditMemoRequestWrapper {
        @AuraEnabled public Id invoiceRecordId;
        @AuraEnabled public Map<Id, Decimal> invoiceItemIdToAmountMap;
        @AuraEnabled public Decimal totalAmount;
    }
   
   
 
}