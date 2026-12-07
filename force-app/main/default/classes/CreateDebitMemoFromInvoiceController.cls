public without sharing class CreateDebitMemoFromInvoiceController {
    
    @AuraEnabled
    public static List<InvoiceLineItemWrapper> getInvoiceLineItemByInvoiceId(String InvoiceId){
        System.debug('InvoiceId: '+InvoiceId);
        List<InvoiceLineItemWrapper> InvoiceLineItemWrapperList = new List<InvoiceLineItemWrapper>();
        if(String.isNotBlank(InvoiceId)){
            for(Invoice_Item__c invLine : [SELECT Id, Name, Due_Amount_Number__c, Description__c,
                                            Invoice__r.Customer_Unit__r.Project__r.Project_Currency__c,
                                            Invoice__c,Invoice__r.Name, BalanceToPay__c, Item_Type__c, 
                                            Status__c, Invoice__r.Invoice_Due_Date__c,VAT_Amount__c
                                            from Invoice_Item__c where Invoice__c =:Id.valueOf(InvoiceId)]){
                                                System.debug('inside If');
                InvoiceLineItemWrapperList.add(new InvoiceLineItemWrapper(invLine));
                                                System.debug('inside Ifafter '+InvoiceLineItemWrapperList);
            }
        }
        
        return InvoiceLineItemWrapperList;
    }



    @AuraEnabled
    public static string createDebitMemo(String InvoiceId, List<resInvoiceListWrapper> InvData, Decimal TotalAmt){
        try {
            System.debug('Adjust Amount'+InvData);
            List<Invoice_Item__c> invItemListToUpdate = new List<Invoice_Item__c>();
            Map<Id,Decimal> invItemIdAdjAmtMap = new Map<Id,Decimal>();
            for(resInvoiceListWrapper invLine : InvData){
                invItemIdAdjAmtMap.put(invLine.itemId, invLine.adjAmount);
            }
            Decimal vat;
            if(invItemIdAdjAmtMap.size() > 0){
                List<Invoice_Item__c> invLineItemList = [Select Id, Adjust_Amount__c,VAT__c from Invoice_Item__c where Id in: invItemIdAdjAmtMap.keySet()];

                vat = invLineItemList[0].VAT__c;
                for(Invoice_Item__c invLine : invLineItemList){
					invLine.Adjust_Amount__c = (invLine.Adjust_Amount__c != null) ? invLine.Adjust_Amount__c + invItemIdAdjAmtMap.get(invLine.Id) : invItemIdAdjAmtMap.get(invLine.Id);
                    //invLine.Adjust_Amount__c = (invLine.Adjust_Amount__c != null) ? invLine.Adjust_Amount__c - invItemIdAdjAmtMap.get(invLine.Id) : -invItemIdAdjAmtMap.get(invLine.Id);
                    invItemListToUpdate.add(invLine);
            	 }
            }
            
            Invoice__c invoiceRecord = [Select Id, Adjusted__c,Currency__c, Customer_Unit__c, Customer_Unit__r.Project__r.Project_Currency__c from Invoice__c where Id=:InvoiceId];

            Debit_Memo__c debitMemo = new Debit_Memo__c();
            debitMemo.Currency__c = invoiceRecord.Currency__c;
            debitMemo.Customer_Unit__c = invoiceRecord.Customer_Unit__c;
            debitMemo.Debit_Amount_Number__c = totalAmt;
            debitMemo.Applied_Amount_Number__c = totalAmt;
            debitMemo.Invoice__c = InvoiceId;
            debitMemo.Vat__c = (vat != null && vat > 0) ? vat : 0;
            debitMemo.Debit_Memo_Date__c = System.today();
            debitMemo.GL_Date__c = System.today();
            debitMemo.Synch_Debit_Memo_to_Oracle__c = true;
            insert debitMemo;

            if(debitMemo.Id != null){
                if(invItemListToUpdate.size() > 0){
                    update invItemListToUpdate;
                }
                
                if(invoiceRecord.Adjusted__c == false){
                    invoiceRecord.Adjusted__c = true;
                    update invoiceRecord;
                }
                return String.valueOf(debitMemo.Id);
            } else{
                return 'Error';
            }
            
            
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<Map<String, String>> getInvoicesByCustomerUnit(Id customerUnitId) {
        List<Map<String, String>> invoiceOptions = new List<Map<String, String>>();
        
        if (customerUnitId == null) {
            return invoiceOptions;
        }

        for (Invoice__c inv : [
            SELECT Id, Name 
            FROM Invoice__c 
            WHERE Customer_Unit__c = :customerUnitId
            ORDER BY CreatedDate DESC
        ]) {
            invoiceOptions.add(new Map<String, String>{
                'label' => inv.Name,
                'value' => inv.Id
            });
        }

        return invoiceOptions;
    }
            

    public class InvoiceLineItemWrapper{
        @AuraEnabled public String invoiceItemId;
        @AuraEnabled public String invoiceName;
        @AuraEnabled public String invoiceItemName;
        @AuraEnabled public Decimal dueAmount;
        @AuraEnabled public Decimal adjustAmount;
        @AuraEnabled public Date paymentDate;
        @AuraEnabled public String itemType;
        @AuraEnabled public String description;
        @AuraEnabled public String status;
        @AuraEnabled public String projCurrency;

        public InvoiceLineItemWrapper(Invoice_Item__c item){
            this.invoiceItemId = item.Id;
            this.invoiceItemName = item.Name;
            //this.dueAmount = item.Due_Amount_Number__c+item.VAT_Amount__c;
            this.dueAmount = item.BalanceToPay__c;
            this.status = item.Status__c;
            this.invoiceName = item.Invoice__r.Name;
            this.itemType = item.Item_Type__c;
            this.description = item.Description__c;
            this.paymentDate = item.Invoice__r.Invoice_Due_Date__c;
            this.projCurrency = item.Invoice__r.Customer_Unit__r.Project__r.Project_Currency__c;
        }
    }
    
    public class resInvoiceListWrapper{
       	@AuraEnabled public String itemId{ get;set; }
        @AuraEnabled public Decimal adjAmount{ get;set; }
    }

}