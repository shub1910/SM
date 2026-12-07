public without sharing class Auto_Timeout_URRF_After_SLA implements Database.Batchable<SObject>, Database.Stateful {
    
    public Set<Id> customerUnitIds = new Set<Id>();
    public Database.QueryLocator start(Database.BatchableContext BC) {
        DateTime currentDateTime = System.now();
        Set<String> dealStatusValues = new Set<String> { 'Timed Out', 'Transferred','Cancelled','URF Time Out','Proof Of Payment Rejected','KYC Rejected','Token Payment Rejected','Auto Rejected','Auto Cancelled','Rejected','Sold'};
            String query = 'SELECT Id, URRF_Signed__c, Deal_Status__c, Due_Date_For_URRF_sign__c, URRF_Sent_For_Sign_Date__c, Inventory__r.By_Pass_URRF_Timeout__c FROM Sales_Booking__c'; 
        query = query + ' WHERE URRF_Signed__c = FALSE AND URRF_Generated__c= true AND URRF_Sent_For_Sign_Date__c != null AND URRF_Sent_For_Sign_Date__c <=:currentDateTime AND URRF_Generated__c = TRUE AND Deal_Status__c NOT IN:dealStatusValues'; 
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext BC, List<Sales_Booking__c> scope) {
        
        List<Sales_Booking__c> sbList = new List<Sales_Booking__c>();
        Set<Id> sbIds = new Set<Id>();
        for(Sales_Booking__c sb :scope) {
            if(sb.URRF_Sent_For_Sign_Date__c != null && !sb.Inventory__r.By_Pass_URRF_Timeout__c) {
                // DateTime dueDateTime = sb.URRF_Sent_For_Sign_Date__c.addHours(Integer.ValueOf(System.Label.AutoTimeOutURRF_Hours));
                DateTime currentDateTime = System.now();
                // if(dueDateTime < currentDateTime) {     
                System.debug('currentDateTimet=='+currentDateTime+'=='+sb.Due_Date_For_URRF_sign__c);              //K1
                if(currentDateTime >= sb.Due_Date_For_URRF_sign__c) {    //K1
                    System.debug('Eligible for TimeOut'+sb.id);
                    sb.Prior_Status__c = sb.Deal_Status__c;             //K1
                    sb.Cancellation_Date__c = System.today();           //K1
                    sb.Deal_Rejection_Datetime__c = System.now();        //K1
                    sb.Cancellation_Reason__c = 'URF Time Out';         //K1
                    sb.Deal_Status__c = 'URF Time Out';
                    sbList.add(sb);
                    sbIds.add(sb.Id);
                } else {
                    System.debug('NOt Eligible for TimeOut');
                }
            }
        }
        
        if(!sbList.isEmpty()){
            UPDATE sbList;
        }
        
        //Added by teja
        Set<Inventory__c > invList = new Set<Inventory__c >();
        if(!sbIds.isEmpty()) {
            List<Customer_Unit__c> cuList = [SELECT Id, Inventory__c, Inventory_Status__c, Inventory__r.By_Pass_URRF_Timeout__c FROM Customer_Unit__c WHERE Sales_Booking__c IN :sbIds];
            
            Set<Id> invIds = new Set<Id> ();
            for(Customer_Unit__c cu :cuList) {
                if(!cu.Inventory__r.By_Pass_URRF_Timeout__c) { 
                    if(cu.Inventory__c != null) { 
                        invIds.add(cu.Inventory__c);
                        customerUnitIds.add(cu.Id);
                    }
                }
            }
            List<String> investorPicklistVals = new List<String> {'Bulk Deal', 'Investor Deal', 'Underwriting'};
                if(!invIds.isEmpty()){
                    List<Inventory__c> invListRec = [SELECT Id, User__c, Investor__c, is_JV__c,Inventory_Status__c, Generic_Inventory__c FROM Inventory__c where Id in : invIds];
                    for(Inventory__c inv :invListRec) {
                        inv.prior_status_Cancellation__c = inv.Inventory_Status__c; //K1
                        inv.Inventory_Status__c = 'URRF Voiding In Progress';
                        invList.add(inv);
                    }
                }
        }
        
        if(!invList.isEmpty()){
            Database.update(new List<Inventory__c> (invList), false);
        }    
    }
    
    public void finish(Database.BatchableContext BC) {
        if(!customerUnitIds.isEmpty()) {
            System.debug('Customer Unit Ids to be processed ==>'+ JSON.serialize(customerUnitIds));
            docuSignServiceHandlerBatch batchJob = new docuSignServiceHandlerBatch(customerUnitIds);
            Database.executeBatch(batchJob, 1);
        }
    }
}