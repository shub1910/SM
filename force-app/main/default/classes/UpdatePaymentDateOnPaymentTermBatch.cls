public class UpdatePaymentDateOnPaymentTermBatch implements Database.Batchable<sObject>,Database.Stateful, Schedulable{
    public void execute(SchedulableContext SC) {
        // to invoke the batch class
        Database.executeBatch(new UpdatePaymentDateOnPaymentTermBatch()); 
    }
    
    public Database.QueryLocator start(Database.BatchableContext BC){
        return Database.getQueryLocator([SELECT Id, Name,Payment_Date__c,Milestone__c, Milestone__r.Type__c, Milestone__r.Name,Milestone__r.Event_Type__c, 
                                             Milestone__r.Days__c, Milestone__r.Months__c,  Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Project__c, 
                                             Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Project__r.Anticipated_Completion_Date__c, Forecast_Payment_Date__c,
                                             Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Project__r.Anticipated_Handover_Date__c,  
                                             Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Completion_Date__c, Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Handover_Date__c,
                                             Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Estimated_Completion_Date__c, 
                                             Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Estimated_Handover_Date__c,
                                             Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Floor__r.Anticipated_Completion_Date__c,
                                             Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Floor__r.Completion_Date__c,
                                             Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Floor__r.Handover_Date__c,
                                             Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Floor__r.Anticipated_Handover_Date__c
                                             FROM Payment_Line_Item__c WHERE Milestone__r.Type__c ='Date Based' and Selected_Payment_Plan__r.Is_Active__c = true and 
                                             Milestone__r.Active__c =true and Selected_Payment_Plan__r.Payment_Plan__c != null and
                                             (Payment_Date__c = null or  Forecast_Payment_Date__c = null)]);    
        
        }
    
    
    public void execute(Database.BatchableContext BC, List<Payment_Line_Item__c> paymentTermList){
        String commId;
        try{
            List<Payment_Line_Item__c> paymentLineItemListToUpdate = new List<Payment_Line_Item__c>();
            Map<Id,Payment_Line_Item__c> paymentLineItemMapToUpdate = new Map<Id,Payment_Line_Item__c>();
            Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
            
            for(Payment_Line_Item__c pl: paymentTermList){
                System.debug('initial pl '+pl);
                commId = pl.Id;
                if(pl.Milestone__r.Event_Type__c != null){
                        System.debug('inside COMPLETION DATE');
                        if(pl.Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Floor__r.Completion_Date__c !=null){
                            System.debug('Inside Floor__r.Completion_Date__c ');
                            Date paydate = pl.Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Floor__r.Completion_Date__c;
                            If(pl.Milestone__r.Event_Type__c == 'Months' && pl.Milestone__r.Months__c != null){
                                pl.Payment_Date__c =paydate.addMonths(Integer.valueOf(pl.Milestone__r.Months__c));
                                paymentLineItemMapToUpdate.put(pl.Id,pl);
                            }
                            else if(pl.Milestone__r.Event_Type__c == 'Days' && pl.Milestone__r.Days__c != null){
                                pl.Payment_Date__c =paydate.addDays(Integer.valueOf(pl.Milestone__r.Days__c));
                                paymentLineItemMapToUpdate.put(pl.Id,pl);
                            } 
                        }
                        else if(pl.Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Completion_Date__c != null){
                           System.debug('Inside Building__r.Completion_Date__c ');
                            Date paydate = pl.Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Completion_Date__c;
                            If(pl.Milestone__r.Event_Type__c == 'Months' && pl.Milestone__r.Months__c != null){
                                pl.Payment_Date__c =paydate.addMonths(Integer.valueOf(pl.Milestone__r.Months__c));
                                paymentLineItemMapToUpdate.put(pl.Id,pl);
                            }
                            else if(pl.Milestone__r.Event_Type__c == 'Days' && pl.Milestone__r.Days__c != null){
                                pl.Payment_Date__c =paydate.addDays(Integer.valueOf(pl.Milestone__r.Days__c));
                                paymentLineItemMapToUpdate.put(pl.Id,pl);
                            } 
                        }   
                    
                   
                        if (pl.Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Floor__r.Anticipated_Completion_Date__c != null) {
                            System.debug('Inside Floor__r.Anticipated_Completion_Date__c ');
                            Date paydate = pl.Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Floor__r.Anticipated_Completion_Date__c;
                            if (pl.Milestone__r.Event_Type__c == 'Months' && pl.Milestone__r.Months__c != null) {
                                pl.Forecast_Payment_Date__c = paydate.addMonths(Integer.valueOf(pl.Milestone__r.Months__c));
                                paymentLineItemMapToUpdate.put(pl.Id, pl);
                            } else if (pl.Milestone__r.Event_Type__c == 'Days' && pl.Milestone__r.Days__c != null) {
                                pl.Forecast_Payment_Date__c = paydate.addDays(Integer.valueOf(pl.Milestone__r.Days__c));
                                paymentLineItemMapToUpdate.put(pl.Id, pl);
                            }
                        } 
                        else if(pl.Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Estimated_Completion_Date__c != null){
                            System.debug('Inside Building__r.Estimated_Completion_Date__c ');
                            Date paydate = pl.Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Estimated_Completion_Date__c;
                            If(pl.Milestone__r.Event_Type__c == 'Months' && pl.Milestone__r.Months__c != null){
                                pl.Forecast_Payment_Date__c =paydate.addMonths(Integer.valueOf(pl.Milestone__r.Months__c));
                                //paymentLineItemListToUpdate.add(pl);
                                paymentLineItemMapToUpdate.put(pl.Id,pl);
                            }
                            else if(pl.Milestone__r.Event_Type__c == 'Days' && pl.Milestone__r.Days__c != null){
                                pl.Forecast_Payment_Date__c =paydate.addDays(Integer.valueOf(pl.Milestone__r.Days__c));
                                //paymentLineItemListToUpdate.add(pl);
                                paymentLineItemMapToUpdate.put(pl.Id,pl);
                            } 
                        }
                        else if(pl.Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Project__r.Anticipated_Completion_Date__c != null){
                            System.debug('Inside Building__r.Project__r.Anticipated_Completion_Date__c ');
                            Date paydate = pl.Selected_Payment_Plan__r.Payment_Plan__r.Building__r.Project__r.Anticipated_Completion_Date__c;
                            If(pl.Milestone__r.Event_Type__c == 'Months' && pl.Milestone__r.Months__c != null){
                                pl.Forecast_Payment_Date__c =paydate.addMonths(Integer.valueOf(pl.Milestone__r.Months__c));
                                //paymentLineItemListToUpdate.add(pl);
                                paymentLineItemMapToUpdate.put(pl.Id,pl);
                            }
                            else if(pl.Milestone__r.Event_Type__c == 'Days' && pl.Milestone__r.Days__c != null){
                                pl.Forecast_Payment_Date__c =paydate.addDays(Integer.valueOf(pl.Milestone__r.Days__c));
                                //paymentLineItemListToUpdate.add(pl);
                                paymentLineItemMapToUpdate.put(pl.Id,pl);
                            } 
                        }
                    }
                
                else if(pl.Payment_Date__c != null && pl.Forecast_Payment_Date__c == null){
                    pl.Forecast_Payment_Date__c = pl.Payment_Date__c;
                    paymentLineItemMapToUpdate.put(pl.Id,pl);
                }   

                System.debug('Final pl >>'+pl);
            }
            paymentLineItemListToUpdate = paymentLineItemMapToUpdate.values();
            System.debug('Count paymentLineItemListToUpdate >>'+paymentLineItemListToUpdate.size());
          
            if(paymentLineItemListToUpdate.size() > 0){
                List<Database.SaveResult> srs  = database.update(paymentLineItemListToUpdate, false);// Temporatry Code Comment
                for(Integer i = 0; i < srs.size(); i++){
                    if(!srs[i].isSuccess())  errors.put(paymentLineItemListToUpdate[i].Id , srs[i].getErrors());
                }
                if(!errors.isEmpty() || Test.isRunningTest())	Logger.exceptionMultipleRecords(errors, 'Updating payment date or forcast date in payment Terms Failed', 'UpdatePaymentDateOnPaymentTermBatch', 'execute()');                                        
                //update paymentLineItemListToUpdate;
            } 
        }catch(exception e){
            //Logger.exceptionSetup(e, commId,'payment date or forcast payment date update failed', 'UpdatePaymentDateOnPaymentTermBatch','execute()');
        }  
    }
    
    public void finish(Database.BatchableContext BC){
    }
    
    
}