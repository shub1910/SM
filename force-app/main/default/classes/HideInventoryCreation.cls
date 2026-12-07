public with sharing class HideInventoryCreation {

    // Method to get all related inventories for a given Sales Booking ID
    @InvocableMethod(
        label='Create Inventories To Hide' 
        description='this makes sure the related inventories gets hidden for the property consultant'
    )
    public static void createHideInventories(List<HideInventoryRequest> request) {
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours'];
        for (HideInventoryRequest req : request) {
            
            Customer_Unit__c customerUnit=[SELECT Id,Inventory__c FROM Customer_Unit__c  WHERE Sales_Booking__c = :req.salesBookingId limit 1];
            
            DateTime baseDateTime = BusinessHours.add(bh.Id, system.now(), (Integer.ValueOf(req.minutesToAdd))*60*1000);
            Hide_Inventory__c[] hideInv=[SELECT Id,Due_Date__c,Inventory__c, User__c from Hide_Inventory__c where User__c=:UserInfo.getUserId() AND Inventory__c=:customerUnit.Inventory__c limit 1];

            Hide_Inventory__c hide=new Hide_Inventory__c();
            if(!hideInv.isEmpty()){
                hide.Id=hideInv[0].Id;
            }else{
                hide.Inventory__c=customerUnit.Inventory__c;
                hide.User__c=UserInfo.getUserId();
            }
            hide.Reason_for_Hiding__c =req.reasonToHide;
            hide.Due_Date__c =baseDateTime;
            upsert hide;

        }

    }

    /**
     * Inner class to define the input parameters for the invocable method
     */
    public class HideInventoryRequest {
        @InvocableVariable(
            label='Sales Booking Id' 
            description='Current Sales Booking Id'
            required=true
        )
        public String salesBookingId;

        @InvocableVariable(
            label='Minutes to Add' 
            description='Sets according to business hours'
            required=true
        )
        public Integer minutesToAdd;

        @InvocableVariable(
            label='Reason For Hiding inventory' 
            description=''
            required=true
        )
        public String reasonToHide;
    }
}


/* This is old logic where creating duplicate records.

public with sharing class HideInventoryCreation {

    // Method to get all related inventories for a given Sales Booking ID
    @InvocableMethod(
        label='Create Inventories To Hide' 
        description='this makes sure the related inventories gets hidden for the property consultant'
    )
    public static void createHideInventories(List<HideInventoryRequest> request) {
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours'];
        for (HideInventoryRequest req : request) {
            
            // Query to get all Inventories related to Customer Units of the given Sales Booking
            List<Inventory__c> relatedInventories = [
                SELECT Id, Name 
                FROM Inventory__c  
                WHERE Id IN (
                    SELECT Inventory__c  
                    FROM Customer_Unit__c 
                    WHERE Sales_Booking__c = :req.salesBookingId
                )
            ];

            DateTime baseDateTime = BusinessHours.add(bh.Id, system.now(), (Integer.ValueOf(req.minutesToAdd))*60*1000);
    
            List<Hide_Inventory__c> hideInvList=new List<Hide_Inventory__c>();
            for(Inventory__c  hideInv:relatedInventories){
                Hide_Inventory__c hide=new Hide_Inventory__c();
                hide.Inventory__c=hideInv.Id;
                hide.User__c=UserInfo.getUserId();
                hide.Reason_for_Hiding__c=req.reasonToHide;
                hide.Due_Date__c =baseDateTime;
                hideInvList.add(hide);
            }
            insert hideInvList;
        }

    }


    public class HideInventoryRequest {
        @InvocableVariable(
            label='Sales Booking Id' 
            description='Current Sales Booking Id'
            required=true
        )
        public String salesBookingId;

        @InvocableVariable(
            label='Minutes to Add' 
            description='Sets according to business hours'
            required=true
        )
        public Integer minutesToAdd;

        @InvocableVariable(
            label='Reason For Hiding inventory' 
            description=''
            required=true
        )
        public String reasonToHide;
    }
}
*/