public class RecalcualtionAR_Batch implements Database.Batchable<sObject>,Database.Stateful, Schedulable{
    
    public Database.QueryLocator start(Database.BatchableContext BC){
        String query = 'select id,name from Customer_Unit__c';
        return Database.getQueryLocator(query); 
    }
    
    public void execute(Database.BatchableContext BC, List<Customer_Unit__c> cuList) {
        
        updateReceipts(cuList);
        updateInvoices(cuList);
        updateCMs(cuList);
        updateDMs(cuList);
        
    }
    
    public void finish(Database.BatchableContext BC){
        
    }
    
    public void execute(SchedulableContext SC) {
        Integer siz = Integer.valueof(System.label.RecalculateARBatchSize);
        Database.executeBatch(new RecalcualtionAR_Batch(),siz); 
    }
    
    
    public static void updateReceipts(List<Customer_Unit__c> cuList){
        
        
        List<Receipt__c> recLst= [select id,Applied_Amount_Number__c,Fund_Transfer_Amount__c, Refund_Amount__c,(select id,type__c,Amount_Number__c, Receipt__c from Transactions__r ) from Receipt__c where Customer_Unit__c in:cuList];
        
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
                system.debug('rec.id>>'+rec.id);
                system.debug(rec.Refund_Amount__c+'>>'+refundAmt);
                rec.Refund_Amount__c = refundAmt;
                updateFlag=true;
            }
            if(rec.Fund_Transfer_Amount__c != ftAmt){
                system.debug('rec.id>>'+rec.id);
                system.debug(rec.Fund_Transfer_Amount__c+'>>'+ftAmt);
                rec.Fund_Transfer_Amount__c = ftAmt;
                updateFlag=true;
            }
            if(rec.Applied_Amount_Number__c != appAmt){
                system.debug('rec.id>>'+rec.id);
                system.debug(rec.Applied_Amount_Number__c+'>>'+appAmt);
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
    public static void updateInvoices(List<Customer_Unit__c> cuList){
        
        List<Invoice__c> invList = [select id,(select id, name,Adjust_Amount__c,Paid_Amount__c,(Select id,Amount_Number__c from Transactions__r) from Invoice_Items__r), (select id, Credit_Amount_inclusive_vat__c,Credit_Amount_Number__c, Applied_Amount_Number__c, Unapplied_Amount__c from  Credit_Memos__r )  from Invoice__c where Customer_Unit__c in:cuList ];
        
        List<Invoice_Item__c> toUpdate = new list<Invoice_Item__c>();
        decimal amt=0;
        decimal pAmt=0;
        boolean updateFlag=false;
        for(Invoice__c inv: invList){
            updateFlag=false;
            amt=0;
            for(Credit_Memo__c  cm:inv.Credit_Memos__r){
                amt+=cm.Credit_Amount_inclusive_vat__c;
            }
            pAmt=0;
            for(Invoice_Item__c  item:inv.Invoice_Items__r){
                for(Transaction__c  txn:item.Transactions__r){
                    pAmt+=txn.Amount_Number__c;
                }
            }
            
            Invoice_Item__c  invItem =  inv.Invoice_Items__r[0];
            if(invItem.Adjust_Amount__c !=amt){
                invItem.Adjust_Amount__c =amt;
                updateFlag=true;
            }
            if(invItem.Paid_Amount__c !=pAmt){
                invItem.Paid_Amount__c =pAmt;
                updateFlag=true;
            }
            
            if(updateFlag==true){		
                toUpdate.add(invItem);
            }
        }
        
        if(toUpdate!=null && toUpdate.size()>0){
            update toUpdate;
            system.debug('toUpdate>>>'+toUpdate.size());
        }
        
    }
    public static void updateCMs(List<Customer_Unit__c> cuList){
        
        
        List<Credit_Memo__c> itemLst =[select Name,Credit_Amount_inclusive_vat__c, Applied_Amount_Number__c,Fund_Transfer_Amount__c,Refund_Amount__c,(select id, type__c,Amount_Number__c from Transactions__r)  from Credit_Memo__c where Customer_Unit__c in:cuList ];
        
        system.debug('itemLst>>>'+itemLst.size());
        
        decimal amt=0;
        decimal refundAmt=0;
        decimal ftAmt=0;
        Boolean updateFlag=false;
        List<Credit_Memo__c> toUpdate = new list<Credit_Memo__c>();
        
        for(Credit_Memo__c invItem: itemLst){
            
            amt=0;
            refundAmt=0;
            ftAmt=0;
            updateFlag=false;
            
            for(Transaction__c tr:invItem.Transactions__r){
                if(tr.type__c=='Fund Transfer')
                    ftAmt+=tr.Amount_Number__c;
                else if(tr.type__c=='Refund'){
                    refundAmt+=tr.Amount_Number__c;
                }
                else
                    amt+=tr.Amount_Number__c;
            }
            system.debug(invItem.Applied_Amount_Number__c+'>> '+ amt);
            
            if(invItem.Applied_Amount_Number__c!=amt){
                invItem.Applied_Amount_Number__c =amt;
                updateFlag=true;
            } 
            if(invItem.Fund_Transfer_Amount__c!=ftAmt){
                invItem.Fund_Transfer_Amount__c =ftAmt;
                updateFlag=true;
            } 
            if(invItem.Refund_Amount__c!=refundAmt){
                invItem.Refund_Amount__c =refundAmt;
                updateFlag=true;
            }
            if(updateFlag==true)
                toUpdate.add(invItem);
        }
        
        system.debug('toUpdate>>>'+toUpdate.size());
        if(toUpdate!=null && toUpdate.size()>0){
            update toUpdate;
            system.debug('toUpdate>>>'+toUpdate.size());
        }
        
    }
    
    public static void updateDMs(List<Customer_Unit__c> cuList){
        
        List<Debit_Memo__c> itemLst =[select Name, Applied_Amount_Number__c,(select id, type__c,Amount_Number__c from Transactions__r)  from Debit_Memo__c where Customer_Unit__c in:cuList];
        
        system.debug('itemLst>>>'+itemLst.size());
        
        decimal amt=0;
        Boolean updateFlag=false;
        List<Debit_Memo__c> toUpdate = new list<Debit_Memo__c>();
        
        for(Debit_Memo__c obj: itemLst){
            
            amt=0;
            updateFlag=false;
            
            for(Transaction__c tr:obj.Transactions__r){		
                amt+=tr.Amount_Number__c;
            }
            system.debug(obj.Applied_Amount_Number__c+'>> '+ amt);
            
            if(obj.Applied_Amount_Number__c!=amt){
                obj.Applied_Amount_Number__c =amt;
                updateFlag=true;
            } 
            if(updateFlag==true)
                toUpdate.add(obj);
        }
        
        system.debug('toUpdate>>>'+toUpdate.size());
        if(toUpdate!=null && toUpdate.size()>0){
            update toUpdate;
            system.debug('toUpdate>>>'+toUpdate.size());
        }
        
    }
}