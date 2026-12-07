public with sharing class CustomerUnitdldNoticeEmailInvoker {
    
    
    @AuraEnabled
    public static String invokeDLDNoticeBatch(Id recordId) {
        if (recordId == null) {
            return 'Error: Record Id is missing.';
        }
        
        try {
            
            Id customerUnitId;
            Set<Id> recordsWithNotice =  new  Set<Id>();
            Set<Id> recordIds = new Set<Id>();
            Set<Id> terIds = new Set<Id>();
            String sObjName = recordId.getSObjectType().getDescribe().getName();
            
            if (sObjName == 'Customer_Unit__c') {
                system.debug(' cusunit entry');
                // Direct CU call
                customerUnitId = recordId;
                recordIds.add(customerUnitId);
                recordsWithNotice = CustomerUnitDLDNoticeEmailBatch.getCustomerUnitsWithDefaulterNotice(recordIds);
            }
            else if (sObjName == 'Termination_Notices__c') {
                system.debug(' termination entry');
                // Query to fetch CU from termination notice
                Termination_Notices__c tn = [
                    SELECT Id, Customer_Unit__c
                    FROM Termination_Notices__c
                    WHERE Id = :recordId
                    LIMIT 1
                ];
                
                if (tn.Customer_Unit__c == null) {
                    return 'Error: Termination Notice does not have a linked Customer Unit.';
                }
                customerUnitId = tn.Customer_Unit__c;
                terIds.add(tn.Id);
                  recordIds.add(customerUnitId);
                recordsWithNotice = CustomerUnitDLDNoticeEmailBatch.getCustomerUnitsWithDefaulterNotice(terIds);
            }
            else {
                return 'Error: Unsupported record type.';
            }
            
            system.debug(' finalrecordids ' + recordIds);
            
            // Check if DLD Notice already sent
            Customer_Unit__c cu = [
                SELECT Id, DLD_Notice_Sent__c, Sales_Booking__c
                FROM Customer_Unit__c 
                WHERE Id = :customerUnitId
                LIMIT 1
            ];
            
            if (cu.Sales_Booking__c != null) {
                List<Buyer__c> buyers = [
                    SELECT Id, Name, Email__c 
                    FROM Buyer__c 
                    WHERE Sales_Booking__c = :cu.Sales_Booking__c
                ];
                
                for (Buyer__c b : buyers) {
                    if (String.isBlank(b.Email__c)) {
                        return 'Error: Email address is missing for some of the buyers.Please update and try again.';
                    }
                }
            }
            
            if (cu.DLD_Notice_Sent__c) {
                return 'Error:DLD Notice has already been sent for this customer!!!!';
            }
            
            
            
            if (recordsWithNotice.isEmpty()) {
                return 'Error: No DLD Termination Notice PDF found for this record.';
            }
            
            
            Database.executeBatch(new CustomerUnitDLDNoticeEmailBatch(recordIds), 1);
            return 'DLD Notice Email Success.';
        } catch (Exception e) {
            System.debug('Error while invoking DLD Notice batch: ' + e.getMessage());
            return 'Error: ' + e.getMessage();
        }
    }    
    
    
}