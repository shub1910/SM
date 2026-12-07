public without sharing class EOITriggerHandler {
    public static Boolean bypassTriggerByCode = false;

    public static void updateManagers(List<EOI__c> eoiList) {
        if(bypassTriggerByCode) {
            return; 
        }

        User currentUser = [SELECT Id, Name, ManagerId, Manager.ManagerId, Manager.Profile.Name, Manager.Manager.Profile.Name FROM User WHERE Id =:UserInfo.getUserId() LIMIT 1];
        System.debug('Inside Before'+ currentUser);
        for(EOI__c eoi :eoiList) {
            if(eoi.ownerId == currentUser.Id && !test.isRunningTest()) {
                System.debug('Inside eoi'+ eoi);
                UserWrapper userWrappedData = getManagers(currentUser);
                eoi.Sales_Manager__c = userWrappedData.salesDirectorId;
                eoi.Sales_VP__c = userWrappedData.salesVPId;
            }
        }
    }
    
    public static void checkNeedforInfo(List<EOI__c> newEOIList, Map<Id, EOI__c> oldEOIMap) {
        try {
            if(!bypassTriggerByCode) {
                for (EOI__c eoiRecord :newEOIList) {
                    EOI__c oldRecord = oldEOIMap.get(eoiRecord.Id);
                    if (eoiRecord.OwnerId == UserInfo.getUserId()) {
                        String userProfileName = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()].Profile.Name;
                        if (userProfileName != 'Sales Admin' && userProfileName != 'System Administrator') {
                            if (((eoiRecord.Status__c == 'Pending Verification' && oldRecord.Status__c != 'RFI By Sales Admin')|| (eoiRecord.Status__c == 'EOI Received' && oldRecord.Status__c != 'RFI By Finance Team')) && oldRecord.Status__c != 'Pending Documents Upload') {
                                eoiRecord.addError('You are not allowed to update this record unless its status is "Need for Information".');
                            } 
                        }
                    }
                }
            }
        } catch(Exception e) {
            System.debug('Exception Occured---> ' + e.getMessage());
        }
        
    }
    
    public static void calculateTAT(List<EOI__c> eoiRecords) {
        Id businessHoursId = [SELECT Id FROM BusinessHours WHERE Name = 'EOI Business Hours' LIMIT 1].Id;

        Map<String, EOI_TAT__mdt> paymentToMetadataMap = new Map<String, EOI_TAT__mdt>();
        for (EOI_TAT__mdt metadata : [SELECT Mode_of_Payment__c, Task_1__c, Task_2__c, TAT__c FROM EOI_TAT__mdt]) {
            paymentToMetadataMap.put(metadata.Mode_of_Payment__c, metadata);
        }
        
        for (EOI__c record : eoiRecords) {
            if (record.Mode_of_Payment__c != null && paymentToMetadataMap.containsKey(record.Mode_of_Payment__c)) {
                EOI_TAT__mdt metadata = paymentToMetadataMap.get(record.Mode_of_Payment__c);
                System.debug('metadata ' + metadata);
                Integer tatDays = Integer.valueOf(metadata.TAT__c);
                Integer task1Days = Integer.valueOf(metadata.Task_1__c);
                Integer task2Days = Integer.valueOf(metadata.Task_2__c);
                DateTime startTime = DateTime.now();
                DateTime dueDateTime = BusinessHours.add(businessHoursId, startTime, tatDays * 24 * 60 * 60 * 1000);
                record.Due_Date__c = dueDateTime.date();
                record.Task_1__c = task1Days;
                record.Task_2__c = task1Days;
            }
        }
    }

    public static UserWrapper getManagers(User currentUser) {
        System.debug('currentUser' + currentUser);
        UserWrapper userdata = new UserWrapper();
        if(currentUser != null) {
            if(String.isNotEmpty(currentUser.ManagerId)) {
                if(currentUser.Manager.Profile.Name == 'Sales VP') {
                    userdata.userId = currentUser.Id;
                    userdata.salesDirectorId = currentUser.ManagerId;
                    userdata.salesVPId = currentUser.ManagerId;
                } else if(currentUser.Manager.Manager.Profile.Name == 'Sales VP') {
                    userdata.userId = currentUser.Id;
                    userdata.salesDirectorId = currentUser.ManagerId;
                    userdata.salesVPId = currentUser.Manager.ManagerId;
                } 
                
                // else {
                //     userdata.salesDirectorId = '';
                //     userdata.salesVPId = '';
                // }
            }
        }
        System.debug('userDdata ==>'+ JSON.serialize(userdata));
        return userdata;
    }

    public without sharing class UserWrapper {
        @AuraEnabled public String userId { get; set; }
        @AuraEnabled public String salesDirectorId { get; set; }
        @AuraEnabled public String salesVPId { get; set; }
    }

    
}