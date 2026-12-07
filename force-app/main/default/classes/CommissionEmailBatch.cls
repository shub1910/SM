global class CommissionEmailBatch implements Database.Batchable<SObject>, Schedulable {
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        String baseQuery = 'SELECT Id, Status__c, Paid_Date__c, Is_Email_Sent__c, Commission_Category__c, Total_Broker_Commission_Amount__c, ' +
            'Customer_Unit__r.Name, Agency__c, Agency__r.Company_Email__c, Agency__r.Company_Alternate_Email_1__c, ' +
            'Sales_Booking__r.Sales_Manager__r.Email, Sales_Booking__r.Sales_Manager__r.IsActive, ' +
            'Sales_Booking__r.Head_of_Sales__r.Email, Sales_Booking__r.Head_of_Sales__r.IsActive, ' +
            'Sales_Booking__r.Project__r.Name ' +
            'FROM Commission_Detail__c';

        if (!Test.isRunningTest()) {
            baseQuery += ' WHERE Status__c = \'Paid\' AND Paid_Date__c = TODAY AND Is_Email_Sent__c = FALSE AND Commission_Category__c = \'External Commission\'';
        }

        return Database.getQueryLocator(baseQuery);
    }

    global void execute(Database.BatchableContext BC, List<Commission_Detail__c> scope) {
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        List<Commission_Detail__c> toUpdate = new List<Commission_Detail__c>();
        List<Task> tasksToCreate = new List<Task>();

        // Fetch email template
        EmailTemplate template = [
            SELECT Id, Subject, Body
            FROM EmailTemplate
            WHERE DeveloperName = 'Email_on_External_Commission_to_Agency'
            LIMIT 1
        ];

        // Fetch Org-Wide Email Address ID using Custom Label
        Id orgWideEmailId;
        List<OrgWideEmailAddress> owEmails = [
            SELECT Id FROM OrgWideEmailAddress 
            WHERE Address = :Label.OrgWideEmailName 
            LIMIT 1
        ];
        if (!owEmails.isEmpty()) {
            orgWideEmailId = owEmails[0].Id;
        }

        for (Commission_Detail__c record : scope) {
            Set<String> recipients = new Set<String>();

            if (record.Agency__r.Company_Email__c != null)
                recipients.add(record.Agency__r.Company_Email__c);

            if (record.Agency__r.Company_Alternate_Email_1__c != null)
                recipients.add(record.Agency__r.Company_Alternate_Email_1__c);

            // ✅ Include Sales Manager only if active
            if (record.Sales_Booking__r.Sales_Manager__r != null &&
                record.Sales_Booking__r.Sales_Manager__r.IsActive &&
                record.Sales_Booking__r.Sales_Manager__r.Email != null) {
                recipients.add(record.Sales_Booking__r.Sales_Manager__r.Email);
            }

            // ✅ Include Head of Sales only if active
            if (record.Sales_Booking__r.Head_of_Sales__r != null &&
                record.Sales_Booking__r.Head_of_Sales__r.IsActive &&
                record.Sales_Booking__r.Head_of_Sales__r.Email != null) {
                recipients.add(record.Sales_Booking__r.Head_of_Sales__r.Email);
            }

            if (!recipients.isEmpty()) {
                // Prepare email
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(new List<String>(recipients));
                mail.setTargetObjectId(UserInfo.getUserId());
                mail.setTemplateId(template.Id);
                mail.setWhatId(record.Id);
                mail.setOrgWideEmailAddressId(orgWideEmailId);
                mail.setSaveAsActivity(false);
                emailMessages.add(mail);

                // Mark as sent
                record.Is_Email_Sent__c = true;
                toUpdate.add(record);

                // Create task
                if (record.Agency__c != null) {
                    String unit = (record.Customer_Unit__r != null) ? record.Customer_Unit__r.Name : 'Unknown Unit';
                    String project = (record.Sales_Booking__r.Project__r != null) ? record.Sales_Booking__r.Project__r.Name : 'Unknown Project';
                    Decimal amt = record.Total_Broker_Commission_Amount__c;
                    String amountStr = (amt != null) ? amt.setScale(2).format() : '0.00';

                    String subject = 'Notification on External Agency Commission Paid for Unit ' + unit;

                    String body = 'Dear Sir/Madam,\n\n' +
                        'We would like to confirm the External Agency Commission for Unit ' + unit +
                        ' in Project ' + project + ' is paid today.\n\n' +
                        'For commission amount AED: ' + amountStr + '\n\n' +
                        'Thank you for your continued efforts and valuable partnership with Samana Developers.';

                    Id rtId = [SELECT Id FROM RecordType WHERE SObjectType = 'Task' AND DeveloperName = 'Default' LIMIT 1].Id;

                    Task t = new Task();
                    t.RecordTypeId = rtId;
                    t.Subject = subject;
                    t.Description = body;
                    t.Status = 'Completed';
                    t.Priority = 'Normal';
                    t.Task_Type__c = 'Email';
                    t.WhatId = record.Agency__c;
                    t.ActivityDate = Date.today();
                    tasksToCreate.add(t);
                } else {
                    System.debug('❌ Agency__c is null for record: ' + record.Id);
                }
            }
        }

        if (!emailMessages.isEmpty()) {
            //Messaging.sendEmail(emailMessages); //Disabled_Email_Activity - 01/08/2025
        }
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
        if (!tasksToCreate.isEmpty()) {
            try {
                insert tasksToCreate;
            } catch (Exception e) {
                System.debug('❌ Task Insert Error: ' + e.getMessage());
            }
        }
    }

    global void finish(Database.BatchableContext BC) {
        System.debug('✅ Batch execution finished.');
    }

    global void execute(SchedulableContext sc) {
        CommissionEmailBatch batch = new CommissionEmailBatch();
        Database.executeBatch(batch, 200);
    }
}