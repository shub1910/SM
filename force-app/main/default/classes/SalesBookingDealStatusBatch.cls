/*
Class Name: SalesBookingDealStatusBatch
Class Description: Batch class for updating the DealStatus of Sales_Booking__c
Author : Amay Sharma
Created Date : 14/12/2023
*/
public class SalesBookingDealStatusBatch implements Database.Batchable<sObject>, Schedulable{
    
    List<Sales_Booking__c> lstSalesBookingToUpdate = new List<Sales_Booking__c>();
    List<Inventory__c> lstInventoryToUpdate = new List<Inventory__c>();
    List<Customer_Unit__c> customerUnitsToUpdate = new List<Customer_Unit__c>();
    Set<Id> setInventoryIds = new Set<Id>();
    
    public Database.QueryLocator start(Database.BatchableContext BC){
        String query = 'Select Id, Deal_Status__c, Downpayment_Due_Date__c, Token_deposit_due_date__c, DP_OK__c, Token_Acknowledgement__c, '
                        +'(SELECT Id, Status__c, Inventory__c FROM Customer_Units__r) from Sales_Booking__c '
                        +'where (Token_Acknowledgement__c = false OR DP_OK__c = false) AND Deal_Status__c NOT IN (\'Rejected\',\'Timed Out\',\'Expired\')';
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext BC, List<Sales_Booking__c> lstSalesBooking){
        String dealStatus = ConstantUtilityClass.PRE_RESERVED;
        for(Sales_Booking__c sb : lstSalesBooking){
            if(sb.Token_deposit_due_date__c != null){//sb.Downpayment_Due_Date__c != null && 
                if((system.today() > sb.Downpayment_Due_Date__c && sb.DP_OK__c == false) || (system.now() > sb.Token_deposit_due_date__c && sb.Token_Acknowledgement__c == false)){ 
                    sb.Deal_Status__c = 'Timed Out';
                    for(Customer_Unit__c cu : sb.Customer_Units__r){    
                        System.debug('customer unit ::::: '+ cu.Id);
                        cu.Status__c = 'Timed Out';
                        customerUnitsToUpdate.add(cu);
                        if(cu.Inventory__c != NULL){
                            setInventoryIds.add(cu.Inventory__c);
                        }  
                    }
                }
            }            
        }
        for(Id inventoryId : setInventoryIds){
            Inventory__c inventory = new Inventory__c(Id = inventoryId, Inventory_Status__c = 'Available');
            lstInventoryToUpdate.add(inventory);
        }
        
        if(lstInventoryToUpdate != NULL && lstInventoryToUpdate.size() > 0){
            Database.update(lstInventoryToUpdate);
        }
        
        if(customerUnitsToUpdate != NULL && customerUnitsToUpdate.size() > 0){
            Database.update(customerUnitsToUpdate);
        }

        if(lstSalesBooking != NULL && lstSalesBooking.size() > 0){
            Database.update(lstSalesBooking);
        }
    }
    
    public void finish(Database.BatchableContext BC){       
        System.debug('SalesBookingDealStatusBatch execution got finished');
    }
    
    public void execute(SchedulableContext SC) {
        // to invoke the batch class
        Database.executeBatch(new SalesBookingDealStatusBatch()); 
    }
    
}