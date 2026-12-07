global class CustomerUnitFinanceDataBatch implements Database.Batchable<sObject>, Schedulable  {
    
    
    global void execute(SchedulableContext sc) {
       
        CustomerUnitFinanceDataBatch batchJob = new CustomerUnitFinanceDataBatch();
        Database.executeBatch(batchJob, 10);
    }
    
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        
        return Database.getQueryLocator([
            select id from Customer_Unit__c
        ]);
        
    }
    
    global void execute(Database.BatchableContext BC, List<Customer_Unit__c> scope) {
        
        List<ID> custUnitIds = new List<ID>();
        for(Customer_Unit__c sc: scope){
            custUnitIds.add(sc.id);
        }
        
        updateReceipstDetail(custUnitIds);
        updateInvoicesDetail( custUnitIds);
    }
    global void finish(Database.BatchableContext BC) {
        
    }
    
    public static void updateReceipstDetail(List<ID> custUnitIds){
        
        List<Receipt__c> recLst= [select id,Applied_Amount_Number__c,Fund_Transfer_Amount__c, Refund_Amount__c,(select id,type__c,Amount_Number__c, Receipt__c from Transactions__r ) from Receipt__c where Customer_Unit__c =:custUnitIds];
        
        system.debug('recLst>>'+recLst.size());
        List<Receipt__c> recLstToUpdate = new List<Receipt__c>();
        decimal refundAmt=0;
        decimal ftAmt=0;
        decimal appAmt=0;
        boolean updateFlag=false;
        for(Receipt__c rec: recLst){
            appAmt=0;
            ftAmt=0;
            refundAmt=0;
            updateFlag=false;
            
            if(rec.Refund_Amount__c==null)
                rec.Refund_Amount__c=0;
            if(rec.Fund_Transfer_Amount__c==null)
                rec.Fund_Transfer_Amount__c=0;
            if(rec.Applied_Amount_Number__c==null)
                rec.Applied_Amount_Number__c=0;
            
            for(Transaction__c txn : rec.Transactions__r){
                
                if(txn.type__c=='Refund')
                    refundAmt += txn.Amount_Number__c;
                else if(txn.Type__c =='Fund Transfer')
                    ftAmt += txn.Amount_Number__c;
                else
                    appAmt += txn.Amount_Number__c;
                
            }
            
            if(rec.Refund_Amount__c != refundAmt){
               // system.debug('rec.id>>'+rec.id);
               // system.debug(rec.Refund_Amount__c+'>>'+refundAmt);
                rec.Refund_Amount__c = refundAmt;
                updateFlag=true;
            }
            if(rec.Fund_Transfer_Amount__c != ftAmt){
               // system.debug('rec.id>>'+rec.id);
                //system.debug(rec.Fund_Transfer_Amount__c+'>>'+ftAmt);
                rec.Fund_Transfer_Amount__c = ftAmt;
                updateFlag=true;
            }
            if(rec.Applied_Amount_Number__c != appAmt){
                //system.debug('rec.id>>'+rec.id);
                //system.debug(rec.Applied_Amount_Number__c+'>>'+appAmt);
                rec.Applied_Amount_Number__c = appAmt;
                updateFlag=true;
            }
            
            if(updateFlag==true){
                recLstToUpdate.add(rec);
            }
            
        }
        system.debug('rec>>'+recLst.size());
        system.debug('recLstToUpdate>>'+recLstToUpdate.size());
        if(recLstToUpdate.size()>0){
            update recLstToUpdate;
        }
        
    }
    
    public static void updateInvoicesDetail(List<ID> custUnitIds){
        system.debug('custUnitIds>>>'+custUnitIds);
        List<Invoice_Item__c> itemLst =[select Paid_Amount__c,Invoice__r.LastModifiedDate,  id,Invoice__r.id,Invoice__r.Invoice_Status__c ,  Invoice__r.Amount_Paid__c,(select id, Amount_Number__c from Transactions__r) from Invoice_Item__c where  Invoice__r.Customer_Unit__c in:custUnitIds ];
        
        system.debug('itemLst>>>'+itemLst.size());
        
        decimal amt=0;
        List<Invoice_Item__c> toUpdate = new list<Invoice_Item__c>();
        for(Invoice_Item__c invItem: itemLst){
            
            amt=0;
            for(Transaction__c tr:invItem.Transactions__r){
                amt+=tr.Amount_Number__c;
            }
            if(invItem.Paid_Amount__c!=amt){
                invItem.Paid_Amount__c =amt;
                toUpdate.add(invItem);
            }
        }
        
        system.debug('toUpdate>>>'+toUpdate.size());
        if(toUpdate!=null && toUpdate.size()>0){
            update toUpdate;
            system.debug('toUpdate>>>'+toUpdate.size());
        }
    }
    
    
    
    public static void updateInvoicesAdjustDetail(List<ID> custUnitIds){
        
        List<Invoice__c> invList = [select id,(select id, name,Adjust_Amount__c,Paid_Amount__c from Invoice_Items__r), (select id, Credit_Amount_inclusive_vat__c,Credit_Amount_Number__c, Applied_Amount_Number__c, Unapplied_Amount__c from  Credit_Memos__r ) from Invoice__c where Customer_Unit__c in :custUnitIds ];
        
        List<Invoice_Item__c> toUpdate = new list<Invoice_Item__c>();
        decimal amt=0;
        for(Invoice__c inv: invList){
            
            amt=0;
            for(Credit_Memo__c  cm:inv.Credit_Memos__r){
                amt+=cm.Credit_Amount_inclusive_vat__c;
            }
            
            
            Invoice_Item__c  invItem =  inv.Invoice_Items__r[0];
            if(invItem.Adjust_Amount__c!=amt){
            invItem.Adjust_Amount__c =amt;
            toUpdate.add(invItem);
            }
        }
        
        if(toUpdate!=null && toUpdate.size()>0){
            update toUpdate;
            system.debug('toUpdate>>>'+toUpdate.size());
        }
    }
    
}