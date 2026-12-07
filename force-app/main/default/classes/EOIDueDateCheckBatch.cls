global class EOIDueDateCheckBatch implements Database.Batchable<SObject>, Database.Stateful {
    private List<String> emailBodyLines = new List<String>();
    private List<String> emailBodyLines2 = new List<String>();
    private List<String> financeManagerEmails = new List<String>();
    private List<String> cfoEmails = new List<String>();
    
    // Start method
    global Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(
            'SELECT Id, Name, OwnerId,SLA_Email_Sent__c, due_date__c, Task_2__c, Status__c ' +
            'FROM EOI__c ' +
            'WHERE due_date__c = TODAY'
        );
    }
    
    // Execute method
    global void execute(Database.BatchableContext BC, List<SObject> scope) {
        // Fetch Finance Manager emails if not already fetched
        if (financeManagerEmails.isEmpty()) {
            List<User> financeManagers = [SELECT Email FROM User WHERE Profile.Name = 'Finance'];
            for (User fm : financeManagers) {
                financeManagerEmails.add(fm.Email);
            }
        }
        
        if (financeManagerEmails.isEmpty()) {
            System.debug('No active Finance Manager found.');
        }
        
        // Fetch CFO emails if not already fetched
        if (cfoEmails.isEmpty()) {
            List<User> cfoUsers = [SELECT Email FROM User WHERE Profile.Name = 'CFO'];
            for (User cfo : cfoUsers) {
                cfoEmails.add(cfo.Email);
            }
        }
        
        if (cfoEmails.isEmpty()) {
            System.debug('No active CFO found.');
        }
        
        // Process EOI records
        List<EOI__c> recordsToUpdate = new List<EOI__c>();
        
        for (SObject obj : scope) {
            EOI__c record = (EOI__c) obj;
            
            if (record.Status__c == 'Pending Verification') {
                // Immediate notification for 'Pending Verification' status
                emailBodyLines.add('Record Name: ' + record.Name);
            }
            else if (record.Status__c == 'EOI Received' && record.SLA_Email_Sent__c == True){
                // Immediate notification for 'EOI Received' status
                emailBodyLines2.add('Record Name: ' + record.Name);
            } else if (record.Status__c == 'EOI Received' &&  record.SLA_Email_Sent__c == FALSE) {
                // Adjust due date if Task_2__c exists and Status__c = 'EOI Received'
                Integer taskMultiplier = record.Task_2__c == null ? 0 : record.Task_2__c.intValue();
                Integer hoursToAdd = taskMultiplier * 24;
                DateTime originalDueDate = DateTime.newInstance(record.due_date__c.year(), record.due_date__c.month(), record.due_date__c.day());
                DateTime adjustedDueDate = originalDueDate.addHours(hoursToAdd);
                
                System.debug('Original Due Date: ' + originalDueDate);
                System.debug('Adjusted Due Date: ' + adjustedDueDate);
                
                // Update Due_Date__c with the adjusted due date
                record.due_date__c = adjustedDueDate.date();
                record.SLA_Email_Sent__c = True;
                recordsToUpdate.add(record);
            }
        }
        
        // Debug output to confirm which records are added for update
        System.debug('Records to update: ' + recordsToUpdate);
        
        // Update the EOI records with the adjusted due dates
        if (!recordsToUpdate.isEmpty()) {
            try {
                update recordsToUpdate;
                System.debug('EOI records updated with adjusted due dates.');
            } catch (DmlException e) {
                System.debug('Error updating EOI records: ' + e.getMessage());
            }
        } else {
            System.debug('No records to update.');
        }
    }
    
    global void finish(Database.BatchableContext BC) {
        // Fetch User IDs for Finance Managers
        List<Id> financeManagerUserIds = new List<Id>();
        if (!financeManagerEmails.isEmpty()) {
            for (User user : [SELECT Id FROM User WHERE Email IN :financeManagerEmails]) {
                financeManagerUserIds.add(user.Id);
            }
        }
        
        // Fetch User IDs for CFOs
        List<Id> cfoUserIds = new List<Id>();
        if (!cfoEmails.isEmpty()) {
            for (User user : [SELECT Id FROM User WHERE Email IN :cfoEmails]) {
                cfoUserIds.add(user.Id);
            }
        }
        
        // Task 1 Email (Finance Managers)
        if (!emailBodyLines.isEmpty() && !financeManagerUserIds.isEmpty()) {
            Id task1EmailTemplateId = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'EOI_Task_1_Email_Template' LIMIT 1].Id;
            Messaging.MassEmailMessage emailMsg1 = new Messaging.MassEmailMessage(); emailMsg1.setTargetObjectIds(financeManagerUserIds);emailMsg1.setTemplateId(task1EmailTemplateId);emailMsg1.setSaveAsActivity(false);
            
            try {
                //Messaging.sendEmail(new Messaging.MassEmailMessage[] { emailMsg1 }); //Disabled_Email_Activity - 01/08/2025
                System.debug('Task 1 Emails sent to Finance Managers.');
            } catch (Exception e) {
                System.debug('Error sending Task 1 Emails: ' + e.getMessage());
            }
        } else {
            System.debug('No Task 1 records or Finance Manager IDs found.');
        }
        
        // Task 2 Email (CFOs)
        if (!emailBodyLines2.isEmpty() && !cfoUserIds.isEmpty()) {
            Id task2EmailTemplateId = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'EOI_Task_2_Email_Template' LIMIT 1].Id;
            Messaging.MassEmailMessage emailMsg2 = new Messaging.MassEmailMessage(); emailMsg2.setTargetObjectIds(cfoUserIds);emailMsg2.setTemplateId(task2EmailTemplateId);emailMsg2.setSaveAsActivity(false);
            
            try {
                //Messaging.sendEmail(new Messaging.MassEmailMessage[] { emailMsg2 }); //Disabled_Email_Activity - 01/08/2025
                System.debug('Task 2 Emails sent to CFOs.');
            } catch (Exception e) {
                System.debug('Error sending Task 2 Emails: ' + e.getMessage());
            }
        } else {
            System.debug('No Task 2 records or CFO User IDs found.');
        }
    }
}