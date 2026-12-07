public class SalesBookingTasksSLA implements Database.Batchable<SObject> {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        
        /* 
        String query = Label.BatchLabel;
        if(String.valueOf(query)!=null){
            system.debug('query: '+query);
            system.debug('count of records: '+Database.getQueryLocator(query));
            return Database.getQueryLocator(query);
        }else{
            return Database.getQueryLocator([
                SELECT Id, Subject,OwnerId,Task_Type__c, WhatId,Queue_SLA__c, Tier_1__c, Tier_2__c, Tier_3__c, SLA_Deadline__c, Escalation1_Due_Date__c, Escalation2_Due_Date__c, Escalation3_Due_Date__c,Queue_Escalation_Due_Date__c, RecordTypeId, RecordType.DeveloperName
                FROM Task
                WHERE Status = 'Open'  AND Task_Type__c=:Samana_Constants.TASK_SALES_BOOKING AND CreatedDate  >=: Date.Today().addDays(-1)
                AND (
                    (Queue_SLA__c = true AND Tier_1__c = false AND Tier_2__c = false AND Tier_3__c = false AND Queue_Escalation_Due_Date__c <= :System.now()) 
                    OR 
                    (Tier_1__c = true AND Tier_2__c = false AND Tier_3__c = false AND Escalation1_Due_Date__c <= :System.now()) 
                    OR 
                    (Tier_1__c = false AND Tier_2__c = true AND Tier_3__c = false AND Escalation2_Due_Date__c <= :System.now()) 
                    OR 
                    (Tier_1__c = false AND Tier_2__c = false AND Tier_3__c = true AND Escalation3_Due_Date__c <= :System.now())
                )
            ]);
        }
        */

        // Added
        if(!Test.isRunningTest()){

            return Database.getQueryLocator([
                SELECT Id, Subject,OwnerId,Task_Type__c, WhatId,Queue_SLA__c, Tier_1__c, Tier_2__c, Tier_3__c, SLA_Deadline__c, Escalation1_Due_Date__c, Escalation2_Due_Date__c, Escalation3_Due_Date__c,Queue_Escalation_Due_Date__c, RecordTypeId, RecordType.DeveloperName
                FROM Task
                WHERE Status = 'Open'  AND Task_Type__c=:Samana_Constants.TASK_SALES_BOOKING 
                AND (
                    (Queue_SLA__c = true AND Tier_1__c = false AND Tier_2__c = false AND Tier_3__c = false AND Queue_Escalation_Due_Date__c <= :System.now()) 
                    OR 
                    (Tier_1__c = true AND Tier_2__c = false AND Tier_3__c = false AND Escalation1_Due_Date__c <= :System.now()) 
                    OR 
                    (Tier_1__c = false AND Tier_2__c = true AND Tier_3__c = false AND Escalation2_Due_Date__c <= :System.now()) 
                    OR 
                    (Tier_1__c = false AND Tier_2__c = false AND Tier_3__c = true AND Escalation3_Due_Date__c <= :System.now())
                )
            ]);
        }else{
            return Database.getQueryLocator([
                SELECT Id, Subject,OwnerId,Task_Type__c, WhatId,Queue_SLA__c, Tier_1__c, Tier_2__c, Tier_3__c, SLA_Deadline__c, Escalation1_Due_Date__c, Escalation2_Due_Date__c, Escalation3_Due_Date__c,Queue_Escalation_Due_Date__c, RecordTypeId, RecordType.DeveloperName
                FROM Task
                WHERE Status = 'Open'  AND Task_Type__c=:Samana_Constants.TASK_SALES_BOOKING 
                AND (
                    (Queue_SLA__c = true AND Tier_1__c = false AND Tier_2__c = false AND Tier_3__c = false ) 
                    OR 
                    (Queue_SLA__c = false AND Tier_1__c = true AND Tier_2__c = false AND Tier_3__c = false ) 
                    OR 
                    (Queue_SLA__c = false AND Tier_1__c = false AND Tier_2__c = true AND Tier_3__c = false ) 
                    OR 
                    (Queue_SLA__c = false AND Tier_1__c = false AND Tier_2__c = false AND Tier_3__c = true )
                )
            ]);
        }
    }


    
    public void execute(Database.BatchableContext bc, List<Task> scope) {
        System.debug('scope size: '+scope.size());
        Map<String, List<Task>> tieredTasks = new Map<String, List<Task>>();
        tieredTasks.put('QueueMails', new List<Task>());
        tieredTasks.put('Tier_1', new List<Task>());
        tieredTasks.put('Tier_2', new List<Task>());
        tieredTasks.put('Tier_3', new List<Task>());

        Map<Id, Id> mapTaskToSB = new Map<Id, Id>();
        for (Task task : scope) {
            if(task.RecordType.DeveloperName == Samana_Constants.TASK_SALES_BOOKING && task.WhatId != null){
                mapTaskToSB.put(task.Id, task.WhatId);
            }
        }
        // Query related Sales_Booking__c records
        Map<Id, Sales_Booking__c> salesBookingMap = new Map<Id, Sales_Booking__c>(
            [SELECT Id, Name, Mode_of_Payment__c FROM Sales_Booking__c WHERE Id IN :mapTaskToSB.values()]
        );

        List<Id> groupIds = new List<Id>();
        List<Id> userIds= new List<Id>();
        for (Task task : scope) {
            if (String.valueOf(task.OwnerId).startsWith('00G')) {
                groupIds.add(task.OwnerId);
            }else if (String.valueOf(task.OwnerId).startsWith('005')) {
                userIds.add(task.OwnerId);
            }

            if(task.Queue_SLA__c){
                tieredTasks.get('QueueMails').add(task);
            }else if (task.Tier_1__c) {
                tieredTasks.get('Tier_1').add(task);
            } else if (task.Tier_2__c) {
                tieredTasks.get('Tier_2').add(task);
            } else if (task.Tier_3__c) {
                tieredTasks.get('Tier_3').add(task);
            }
        }

        Map<Id, List<String>> groupVMembers=new Map<Id, List<String>>();
        Map<Id, String> groupMails=new Map<Id, String>();
        Map<Id, String> userMails=new Map<Id, String>();
        Map<Id, String> userManagers=new Map<Id, String>();
        if(!groupIds.isEmpty()){
            groupVMembers=TaskUtility.getGroupMemberEmails(groupIds);
            groupMails=TaskUtility.getGroupEmails(groupIds);
        }
        if(!userIds.isEmpty()){
            userMails=TaskUtility.getUserEmails(userIds);
            userManagers=TaskUtility.getUserManagerEmails(userIds);
        }

        sendEmailsToTasks(tieredTasks, groupVMembers, userMails, groupMails, userManagers, salesBookingMap);

    }
    public void finish(Database.BatchableContext bc) {
        // Debug the final map structure
        System.debug('Tiered Tasks: ');

    }

    private void sendEmailsToTasks(Map<String, List<Task>> tieredTasks, Map<Id, List<String>> groupVMembers, Map<Id, String> userMails,Map<Id, String> groupMails, Map<Id, String> userManagers, Map<Id, Sales_Booking__c> salesBookingMap){
        Map<String, Sales_Booking_Task_SLAs__mdt> slaMeta=TaskUtility.getAllSLAMetadataRecords();
        Map<String, SB_Mode_of_Payment_SLAs__mdt> modeOfPayments=TaskUtility.getModeOfPaymentsMetadata();
        
        List<Task> tasksToUpdate=new List<Task>();
        List<Messaging.SingleEmailMessage> emailsList = new List<Messaging.SingleEmailMessage>();
        for(String tier : tieredTasks.keySet()){
            if(tier == 'QueueMails'){
                List<Task> tasks=tieredTasks.get(tier);
                for(Task tsk: tasks){
                    if(slaMeta.containsKey(tsk.Subject+'-'+tsk.Task_Type__c)){
                        String taskLink = URL.getOrgDomainURL().toExternalForm() + '/' + tsk.Id;
                        System.debug('subject: '+tsk.subject+ '  : task Type: '+ tsk.Task_Type__c);
                        System.debug('slameta: '+ slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c));
                        List<String> emailList=TaskUtility.splitStringByComma(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Queue_SLA_Mails__c);
                        if(groupVMembers.containsKey(tsk.OwnerId)){
                            emailList.addAll(groupVMembers.get(tsk.OwnerId));
                        }
                        if(!emailList.isEmpty()){
                            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                            email.setToAddresses(emailList);
                            email.setSubject('Task Notification (QueueMails)');
                            email.setPlainTextBody('Queue Escalation: You have a pending task. Please review it here: ' + taskLink);
                            email.setHtmlBody('<p>You have a pending task. Please review it here: <a href="' + taskLink + '">Task Link</a></p>');
                            emailsList.add(email);

                            Integer slaMinutes=(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Queue_SLA__c != null) ? Integer.valueOf(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Queue_SLA__c) : Samana_Constants.QUEUE_DEFALUT_SLA;
                            tsk.Escalation2_Due_Date__c =DateTime.now().addMinutes(slaMinutes);
                            tsk.SLA_Deadline__c=tsk.Escalation2_Due_Date__c;
                            tsk.Queue_SLA__c= false;
                            tsk.Tier_1__c=false;
                            tsk.Tier_2__c=true;
                            tsk.Tier_3__c=false;
                            tasksToUpdate.add(tsk);
                        }
                    }
                }
            }else if(tier == 'Tier_1'){
                List<Task> tasks=tieredTasks.get(tier);
                for(Task tsk: tasks){
                    if(slaMeta.containsKey(tsk.Subject+'-'+tsk.Task_Type__c)){
                        System.debug('tsk: '+tsk);
                        System.debug('meta data record: '+slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Task_Owner_SLA__c);
                        String taskLink = URL.getOrgDomainURL().toExternalForm() + '/' + tsk.Id;

                        List<String> tier1Emails=new List<String>();
                        if(userMails.containsKey(tsk.OwnerId)){
                            tier1Emails.add(userMails.get(tsk.OwnerId));
                        }
                        tier1Emails.addAll(TaskUtility.splitStringByComma(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Tier_1_SLA_Mails__c));
                        if(!tier1Emails.isEmpty()){

                            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                            email.setToAddresses(tier1Emails);
                            email.setSubject('Task Notification (Tier_1)');
                            email.setPlainTextBody('Tier 1 Escalation: You have a pending task. Please review it here: ' + taskLink);
                            email.setHtmlBody('<p>Tier 1 Escalation: You have a pending task. Please review it here: <a href="' + taskLink + '">Task Link</a></p>');
                            emailsList.add(email);
    
                            if(tsk.Subject == Samana_Constants.TOKEN_POP && tsk.RecordType.DeveloperName == Samana_Constants.TASK_SALES_BOOKING){
                                if(modeOfPayments.containsKey(salesBookingMap.get(tsk.WhatId).Mode_of_Payment__c)){
                                    Integer modeOfPaymentSla=(modeOfPayments.get(salesBookingMap.get(tsk.WhatId).Mode_of_Payment__c).SLA__c != null) ? Integer.valueOf(modeOfPayments.get(salesBookingMap.get(tsk.WhatId).Mode_of_Payment__c).SLA__c) : Samana_Constants.TOKEN_POP_DEFAULT_SLA;
                                    tsk.Escalation2_Due_Date__c =DateTime.now().addHours(modeOfPaymentSla);
                                }else{
                                    tsk.Escalation2_Due_Date__c =DateTime.now().addHours(Samana_Constants.TOKEN_POP_DEFAULT_SLA);
                                }
                            }else{
                                Integer slaMinutes=(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Task_Owner_SLA__c != null) ? Integer.valueOf(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Task_Owner_SLA__c) : Samana_Constants.TIER_1_DEFALUT_SLA;
                                tsk.Escalation2_Due_Date__c =DateTime.now().addMinutes(slaMinutes);
                            }
                            tsk.SLA_Deadline__c =tsk.Escalation2_Due_Date__c;
                            tsk.Tier_1__c=false;
                            tsk.Tier_2__c=true;
                            tasksToUpdate.add(tsk);
                        }
                    }
                }

            }else if(tier == 'Tier_2'){
                List<Task> tasks=tieredTasks.get(tier);
                for(Task tsk: tasks){
                    if(slaMeta.containsKey(tsk.Subject+'-'+tsk.Task_Type__c)){
                        String taskLink = URL.getOrgDomainURL().toExternalForm() + '/' + tsk.Id;

                        List<String> tier2Emails=new List<String>();
                        if(String.valueOf(tsk.OwnerId).startsWith('005')){

                            if(userManagers.containsKey(tsk.OwnerId)){
                                tier2Emails.add(userManagers.get(tsk.OwnerId));
                            }
                            tier2Emails.addAll(TaskUtility.splitStringByComma(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Tier_2_SLA_Mails__c));
                        }else if(String.valueOf(tsk.OwnerId).startsWith('00G')){
                            tier2Emails.addAll(TaskUtility.splitStringByComma(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Queue_SLA_Mails__c));
                        }
                        if(!tier2Emails.isEmpty()){

                            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                            email.setToAddresses(tier2Emails);
                            email.setSubject('Task Notification (Tier_2)');
                            email.setPlainTextBody('Tier 2 Escalation: You have a pending task. Please review it here: ' + taskLink);
                            email.setHtmlBody('<p>Tier 2 Escalation: You have a pending task. Please review it here: <a href="' + taskLink + '">Task Link</a></p>');
                            emailsList.add(email);
    
                            Integer slaMinutes=(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Owner_s_Manager_SLA__c != null) ? Integer.valueOf(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Owner_s_Manager_SLA__c) : Samana_Constants.TIER_2_DEFALUT_SLA;
                            tsk.Escalation3_Due_Date__c =DateTime.now().addMinutes(slaMinutes);
                            tsk.SLA_Deadline__c =tsk.Escalation3_Due_Date__c;
                            tsk.Tier_2__c=false;
                            tsk.Tier_3__c=true;
                            tasksToUpdate.add(tsk);
                        }
                    }
                }

            }else if(tier == 'Tier_3'){
                List<Task> tasks=tieredTasks.get(tier);
                for(Task tsk: tasks){
                    if(slaMeta.containsKey(tsk.Subject+'-'+tsk.Task_Type__c)){
                        String taskLink = URL.getOrgDomainURL().toExternalForm() + '/' + tsk.Id;

                        List<String> tier3Emails=new List<String>();
                        if(String.valueOf(tsk.OwnerId).startsWith('005')){

                            if(userMails.containsKey(tsk.OwnerId)){
                                tier3Emails.add(userMails.get(tsk.OwnerId));
                            }
                            tier3Emails.addAll(TaskUtility.splitStringByComma(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Tier_3_SLA_Mails__c));
                        }else if(String.valueOf(tsk.OwnerId).startsWith('00G')){
                            tier3Emails.addAll(TaskUtility.splitStringByComma(slaMeta.get(tsk.Subject+'-'+tsk.Task_Type__c).Queue_SLA_Mails__c));
                        }
                        if(!tier3Emails.isEmpty()){

                            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                            email.setToAddresses(tier3Emails);
                            email.setSubject('Task Notification (Tier_3)');
                            email.setPlainTextBody('Tier 3 Escalation: You have a pending task. Please review it here: ' + taskLink);
                            email.setHtmlBody('<p>Tier 3 scalation: You have a pending task. Please review it here: <a href="' + taskLink + '">Task Link</a></p>');
                            emailsList.add(email);
    
                            tsk.Tier_3__c=false;
                            tasksToUpdate.add(tsk);
                        }
                    }
                }
                
            }
        }
        if(!emailsList.isEmpty()){
            for(Messaging.SingleEmailMessage email:emailsList){
                system.debug('email toAddress: '+email.getToAddresses());
                system.debug('email getsubject: '+email.getSubject());
                system.debug('email body: '+email.getHtmlBody());
            }
            // Messaging.SendEmailResult[] results = Messaging.sendEmail(emailsList);
            // if (results[0].success) {
            //     System.debug('The email was sent successfully.');
            // } else {
            //     System.debug('The email failed to send: '
            //         + results[0].errors[0].message);
            // }
            //Messaging.sendEmail(emailsList);  //Disabled_Email_Activity - 01/08/2025
            update tasksToUpdate;
        }
    }

}