public class SPAStatusHandler {
    private Map<Id, Customer_Unit__c> customerUnitsToUpdate;
    private Set<Id> customerUnitIdsToCheck;
    
    public SPAStatusHandler() {
        this.customerUnitsToUpdate = new Map<Id, Customer_Unit__c>();
        this.customerUnitIdsToCheck = new Set<Id>();
    }
    
    public void handleEnvelopeInsertion(List<dfsle__EnvelopeStatus__c> newEnvelopes) {
        // Get the prefix for Customer Unit object dynamically
        Schema.DescribeSObjectResult customerUnitDescribe = Schema.SObjectType.Customer_Unit__c;
        String customerUnitPrefix = customerUnitDescribe.getKeyPrefix();
        //Agency
        Schema.DescribeSObjectResult agencyDescribe = Schema.SObjectType.Agency__c;
        String agencyPrefix = agencyDescribe.getKeyPrefix();
        //FGR
        Schema.DescribeSObjectResult FGRDescribe = Schema.SObjectType.Fixed_Guaranteed_Returns__c;
        String fgrPrefix = FGRDescribe.getKeyPrefix();
        
        for(dfsle__EnvelopeStatus__c env : newEnvelopes) {
            if(env.dfsle__SourceId__c != null && env.dfsle__SourceId__c.startsWith(customerUnitPrefix)) {
                if(env.Customer_Unit__c == null) {
                    env.Customer_Unit__c = env.dfsle__SourceId__c;
                }
                
                // Query for related DocuSign envelope
                List<dfsle__Envelope__c> lstenv = [SELECT Id FROM dfsle__Envelope__c WHERE dfsle__DocuSignId__c = :env.dfsle__DocuSignId__c LIMIT 1];
                
                env.Docusign_Envelope__c = !lstenv.isEmpty() ? lstenv[0].Id : null;
            }
            else if(env.dfsle__SourceId__c != null && env.dfsle__SourceId__c.startsWith(agencyPrefix)) {
                if(env.Agency__c == null) {
                    env.Agency__c = env.dfsle__SourceId__c;
                }
                
                // Query for related DocuSign envelope
                List<dfsle__Envelope__c> lstenv = [SELECT Id FROM dfsle__Envelope__c 
                                                 WHERE dfsle__DocuSignId__c = :env.dfsle__DocuSignId__c 
                                                 LIMIT 1];
                
                env.Docusign_Envelope__c = !lstenv.isEmpty() ? lstenv[0].Id : null;
            } else if(env.dfsle__SourceId__c != null && env.dfsle__SourceId__c.startsWith(fgrPrefix)) {
                if(env.Fixed_Guaranteed_Returns__c == null) {
                    env.Fixed_Guaranteed_Returns__c = env.dfsle__SourceId__c;
                }
                
                // Query for related DocuSign envelope
                List<dfsle__Envelope__c> lstenv = [SELECT Id FROM dfsle__Envelope__c 
                                                 WHERE dfsle__DocuSignId__c = :env.dfsle__DocuSignId__c 
                                                 LIMIT 1];
                
                env.Docusign_Envelope__c = !lstenv.isEmpty() ? lstenv[0].Id : null;
            }
        }
    }

    public void handleEnvelopeStatusChanges(List<dfsle__EnvelopeStatus__c> envelopeStatuses) {
        List<dfsle__EnvelopeStatus__c> relevantEnvelopes = new List<dfsle__EnvelopeStatus__c>();
        Set<Id> customerUnitIds = new Set<Id>();
        Set<Id> envelopesToSchedule = new Set<Id>();
        Set<Id> voidedURRFCuIds = new Set<Id>();
        for(dfsle__EnvelopeStatus__c env :envelopeStatuses) {
            if(env.dfsle__EmailSubject__c?.containsIgnoreCase('Booking Form') && env.dfsle__Status__c == 'Completed' && env.dfsle__Status__c != 'Voided' && env.dfsle__Status__c != 'Declined') {
                customerUnitIds.add(env.Customer_Unit__c);
            }

            String envelopeStatus = env.dfsle__Status__c;
            if(env.dfsle__EmailSubject__c?.containsIgnoreCase('Booking Form') && envelopeStatus.equalsIgnoreCase('Voided')) {
                voidedURRFCuIds.add(env.Customer_Unit__c);
            }
        }

        // Handle Booking Form logic
        if(!customerUnitIds.isEmpty()) {
            handleBookingFormCompletion(customerUnitIds);
        } 

        if(!voidedURRFCuIds.isEmpty()) {
            System.debug('Inside voidedURRFCuIds');
            handleonVoidURRF(voidedURRFCuIds);
        }
    }

    private void handleonVoidURRF (Set<Id> customerUnitIds) {
        System.debug('customerUnitIds =>'+ JSON.serialize(customerUnitIds));
        Set<Id> inventoryIdsSet = new Set<Id>();
        List<Customer_Unit__c> updateCU = [SELECT Id, Name, Inventory__c, Sales_Booking__c FROM Customer_Unit__c WHERE Id IN :customerUnitIds];

        for(Customer_Unit__c CU :updateCU) {
            inventoryIdsSet.add(CU.Inventory__c);
        }

        List<Inventory__c> invList = new List<Inventory__c> ();
        Set <String> investorPicklistVals = new Set <String> {'Bulk Deal', 'Investor Deal', 'Underwriting'};
        if(!inventoryIdsSet.isEmpty()) {
            List<Inventory__c> invListRec = [SELECT Id, User__c, Investor__c, is_JV__c, Generic_Inventory__c FROM Inventory__c WHERE Id IN :inventoryIdsSet AND Inventory_Status__c = 'URRF Voiding In Progress'];
            for(Inventory__c inv :invListRec) {
                if((inv.Investor__c != null && investorPicklistVals.contains(inv.Investor__c)) || inv.is_JV__c) {
                    inv.Inventory_Status__c = 'Available';
                    inv.Generic_Inventory__c = false;
                } else {
                    if(inv.User__c!=null) {
                        inv.Generic_Inventory__c = false;
                    } else {
                        inv.Generic_Inventory__c = true;
                    }
                    inv.Allocate_end_date_time__c = null;
                    inv.Allocate_start_date_time__c = null;
                    inv.Inventory_Status__c = 'Available';
                    inv.Auto_Release__c = true;
                }
                inv.Inventory_Sub_Status__c = 'URRF Timeout';
                invList.add(inv);
            }
        }

        if(!invList.isEmpty()) {
            Database.update(new List<Inventory__c> (invList), false);
        }
    }

    private void handleBookingFormCompletion(Set<Id> customerUnitIds) {
        List<Customer_Unit__c> customerUnitsToUpdate = new List<Customer_Unit__c>();
        for(Id cuId : customerUnitIds) {
            customerUnitsToUpdate.add(new Customer_Unit__c( Id = cuId, URF_Signed_Received__c = true));
        }
        
        if(!customerUnitsToUpdate.isEmpty()) {
            update customerUnitsToUpdate;
            updateSalesBookingsForURF(customerUnitIds);
        }
    }

    public void updateSalesBookingsForURF(Set<Id> customerUnitIds) {
        Set<Id> sbIds = new Set<Id>();
       
        for(Customer_Unit__c cu : [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Id IN :customerUnitIds]) {
            if(cu.Sales_Booking__c != null) {
                sbIds.add(cu.Sales_Booking__c);
            }
        }

        Map<Id, Sales_Booking__c> sbMap = new Map <Id, Sales_Booking__c> ([SELECT Id, Deal_Status__c FROM Sales_Booking__c WHERE Id IN :sbIds]);
        Map<Id, List<Customer_Unit__c>> bookingToUnitsMap = new Map<Id, List<Customer_Unit__c>>();
        for(Customer_Unit__c cu : [SELECT Id, Sales_Booking__c, URF_Signed_Received__c, Sales_Booking__r.Deal_Status__c 
                                 FROM Customer_Unit__c 
                                 WHERE Sales_Booking__c IN :sbIds]) {
            if(!bookingToUnitsMap.containsKey(cu.Sales_Booking__c)) {
                bookingToUnitsMap.put(cu.Sales_Booking__c, new List<Customer_Unit__c>());
            }
            bookingToUnitsMap.get(cu.Sales_Booking__c).add(cu);
        }

        List<Sales_Booking__c> salesBookingsToUpdate = new List<Sales_Booking__c>();
        for(Id bookingId : bookingToUnitsMap.keySet()) {
            if(allUnitsSignedURF(bookingToUnitsMap.get(bookingId))) {
                Sales_Booking__c sb = new Sales_Booking__c();
                sb.Id = bookingId;
                sb.URRF_Signed__c = true;
                sb.URRF_Signed_Date_Time__c = system.now();
                sb.URF_Signed_By_Buyer__c = true;
                sb.URF_Signed_By_Buyer_DateTime__c = System.now();
                String dealStatus = sbMap.get(bookingId).Deal_Status__c;
                if(dealStatus.equalsIgnoreCase('URRF Sent')) {
                    sb.Deal_Status__c = 'AML Verification In Progress';
                }
                salesBookingsToUpdate.add(sb);
            }
        }

        if(!salesBookingsToUpdate.isEmpty()) {
            update salesBookingsToUpdate;
        }
    }
    @TestVisible
    private Boolean allUnitsSignedURF(List<Customer_Unit__c> units) {
        for(Customer_Unit__c unit : units) {
            if(!unit.URF_Signed_Received__c) {
                return false;
            }
        }
        return true;
    }
}