public class TaskHandler {
    
    public static void updateDuedateOnTask(List<Task> newList){
        Set<String> processNames = new Set<String>();
        Set<String> taskNames = new Set<String>();
        List<Task> filteredTask = new List<Task>();
        List<Sales_Booking_Task_SLAs__mdt> salesBookingTaskSLAs = new List<Sales_Booking_Task_SLAs__mdt>();
        Map<String,Map<String,Sales_Booking_Task_SLAs__mdt>> processNamesVsTaskName = new Map<String,Map<String,Sales_Booking_Task_SLAs__mdt>>();
        Map<String, Sales_Booking_Task_SLAs__mdt> NFI_Type_V_SLA = new Map<String, Sales_Booking_Task_SLAs__mdt>();
        Map<String, Sales_Booking_Task_SLAs__mdt> NFI_Type_V_DefaultSLA = new Map<String, Sales_Booking_Task_SLAs__mdt>();
        Map<String, SB_Mode_of_Payment_SLAs__mdt> modeofPyamentVMeta = TaskUtility.getModeOfPaymentsMetadata();
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours'];
        for(Task t :newList){
            if(t.Subject != null && t.Task_Type__c != null && t.status == 'Open'){
                processNames.add(t.Task_Type__c);
                if(t.Subject.contains(':')){
                    List<String> splittedSubject = t.Subject.split(':');
                    if(splittedSubject[0] != null){
                        if(splittedSubject[0].endsWith(' ')){
                            taskNames.add((splittedSubject[0].substring(0, splittedSubject[0].length() - 1)).trim());
                            System.debug(taskNames);
                        }else{
                            taskNames.add(splittedSubject[0].trim());
                        }
                        
                   	}
                }else{
                	taskNames.add(t.Subject);
                }
                System.debug(taskNames);
                filteredTask.add(t);
            }
        }
        if(processNames.size() > 0 || taskNames.size() > 0){
            salesBookingTaskSLAs = [SELECT id,Process_Name__c,Queue_SLA__c,Task_Name__c,Task_Owner_SLA__c,Owner_s_Manager_SLA__c,Tier_3__c,Due_Date__c,Recreate_task__c
                                    FROM Sales_Booking_Task_SLAs__mdt
                                    WHERE Process_Name__c IN:processNames AND Task_Name__c IN:taskNames];
        }
        if(salesBookingTaskSLAs.size() > 0){
            for(Sales_Booking_Task_SLAs__mdt metadata :salesBookingTaskSLAs){
                if(metadata.Task_Name__c == Samana_Constants.NEED_FOR_MORE_INFO && metadata.Recreate_task__c != null){
                    NFI_Type_V_SLA.put(metadata.Recreate_task__c, metadata);
                }else if(metadata.Task_Name__c == Samana_Constants.NEED_FOR_MORE_INFO && metadata.Recreate_task__c == null){
                    NFI_Type_V_DefaultSLA.put(metadata.Task_Name__c, metadata);
                }
                if(processNamesVsTaskName.containsKey(metadata.Process_Name__c)){
                    processNamesVsTaskName.get(metadata.Process_Name__c).put(metadata.Task_Name__c, metadata);
                    
                    
                }else{
                    Map<String,Sales_Booking_Task_SLAs__mdt> taskNameVsdata = new  Map<String,Sales_Booking_Task_SLAs__mdt>();
                    taskNameVsdata.put(metadata.Task_Name__c?.toLowerCase(), metadata);
                    processNamesVsTaskName.put(metadata.Process_Name__c,taskNameVsdata);
                }
            }
            System.debug('processNamesVsTaskName: '+JSON.serialize(processNamesVsTaskName));
            for(Task t :filteredTask){
                Long slaMinutes = 1;
                String subjectName;
                if(t.Subject.contains(':')){
                    List<String> splittedSubject = t.Subject.split(':');
                    if(splittedSubject[0] != null){
                        if(splittedSubject[0].endsWith(' ')){
                            subjectName = splittedSubject[0].substring(0, splittedSubject[0].length() - 1).trim();
                           
                        }else{
                           subjectName = splittedSubject[0].trim();
                        }
                        
                   	}
                }else{
                	subjectName = t.Subject;
                }
                if(t.OwnerId != null && String.valueOf(t.OwnerId).startsWith('00G')){
                    // Sales_Booking_Task_SLAs__mdt meta=processNamesVsTaskName.get(t.Task_Type__c).get(subjectName);
                    System.debug(processNamesVsTaskName.containsKey(t.Task_Type__c));
                    System.debug(processNamesVsTaskName.get(t.Task_Type__c).containsKey(subjectName?.toLowerCase()));
                    //System.debug(processNamesVsTaskName.get(t.Task_Type__c).get(subjectName).Recreate_task__c == null);
                    
                    subjectName = subjectName?.toLowerCase();
                        
                        if(processNamesVsTaskName.containsKey(t.Task_Type__c) && processNamesVsTaskName.get(t.Task_Type__c).containsKey(subjectName) && processNamesVsTaskName.get(t.Task_Type__c).get(subjectName).Recreate_task__c == null ){
                            slaMinutes = Integer.ValueOf(processNamesVsTaskName.get(t.Task_Type__c).get(subjectName).Queue_SLA__c);
                            slaMinutes =  slaMinutes*60*1000;
                            t.Queue_Escalation_Due_Date__c = BusinessHours.add(bh.Id, system.now(), slaMinutes); 
                            t.Queue_SLA__c = true;
                            // t.SLA_Deadline__c = t.Queue_Escalation_Due_Date__c;
                            t.Due_Date__c = t.Queue_Escalation_Due_Date__c;
                           // t.ActivityDate = System.today();
                            // if(processNamesVsTaskName.get(t.Task_Type__c).get(subjectName).Due_Date__c != null){
                            //     Integer dueDate = Integer.ValueOf(processNamesVsTaskName.get(t.Task_Type__c).get(subjectName).Due_Date__c);
                            //     t.Due_Date__c = BusinessHours.add(bh.Id, system.now(), dueDate*60*1000);
                            // }
                            
                        }else{
                            if(t.subject == Samana_Constants.NEED_FOR_MORE_INFO && t.Recreate_task__c != null){
                                if(NFI_Type_V_SLA.containsKey(t.Recreate_task__c)){
                                    slaMinutes = Integer.ValueOf(NFI_Type_V_SLA.get(t.Recreate_task__c).Task_Owner_SLA__c);
                                }else{
                                    slaMinutes = Integer.ValueOf(NFI_Type_V_DefaultSLA.get(t.subject).Task_Owner_SLA__c);
                                }
                                // slaMinutes = Integer.ValueOf(NFI_Type_V_SLA.get(t.Recreate_task__c).Queue_SLA__c);
                                slaMinutes =  slaMinutes*60*1000;
                                t.Escalation1_Due_Date__c = BusinessHours.add(bh.Id, system.now(), slaMinutes); 
                                t.Tier_1__c = true;
                                t.Due_Date__c = t.Escalation1_Due_Date__c;
                                //t.ActivityDate = System.today();
                            }
                        }
                    
                }
                else{
                    if(t.subject == Samana_Constants.TOKEN_POP && t.Task_Type__c == Samana_Constants.TASK_SALES_BOOKING){
                        if(modeofPyamentVMeta.containsKey(t.SB_Mode_Of_Payment__c)){
                            slaMinutes =(modeofPyamentVMeta.get(t.SB_Mode_Of_Payment__c).SLA__c != null) ? Integer.ValueOf(modeofPyamentVMeta.get(t.SB_Mode_Of_Payment__c).SLA__c) : Samana_Constants.DEFAULT_SLA;
                        }
                        else{
                            slaMinutes =Samana_Constants.DEFAULT_SLA;
                        }
                        slaMinutes =  slaMinutes*60*1000;
                        t.Escalation1_Due_Date__c = BusinessHours.add(bh.Id, system.now(), slaMinutes); 
                        t.Tier_1__c = true;
                        t.Due_Date__c = t.Escalation1_Due_Date__c;
                        //t.ActivityDate = System.today();

                    }
                    else if(t.subject == Samana_Constants.NEED_FOR_MORE_INFO && t.Recreate_task__c != null){
                        if(NFI_Type_V_SLA.containsKey(t.Recreate_task__c)){
                            slaMinutes = Integer.ValueOf(NFI_Type_V_SLA.get(t.Recreate_task__c).Task_Owner_SLA__c);
                        }else{
                            slaMinutes = Integer.ValueOf(NFI_Type_V_DefaultSLA.get(t.subject).Task_Owner_SLA__c);
                        }
                        slaMinutes =  slaMinutes*60*1000;
                        t.Escalation1_Due_Date__c = BusinessHours.add(bh.Id, system.now(), slaMinutes); 
                        t.Tier_1__c = true;
                        t.Due_Date__c = t.Escalation1_Due_Date__c;
                        //t.ActivityDate = System.today();

                    }
                    else{
                        subjectName = subjectName?.toLowerCase(); // Added by Vikas
                        if(processNamesVsTaskName.containsKey(t.Task_Type__c) && processNamesVsTaskName.get(t.Task_Type__c).containsKey(subjectName)){
                            slaMinutes = Integer.ValueOf(processNamesVsTaskName.get(t.Task_Type__c).get(subjectName).Task_Owner_SLA__c);
                            slaMinutes =  slaMinutes*60*1000;
                            t.Escalation1_Due_Date__c = BusinessHours.add(bh.Id, system.now(), slaMinutes); 
                            t.Tier_1__c = true;
                            // t.SLA_Deadline__c = t.Escalation1_Due_Date__c;
                            t.Due_Date__c = t.Escalation1_Due_Date__c;
                            //t.ActivityDate = System.today();
                            // if(processNamesVsTaskName.get(t.Task_Type__c).get(subjectName).Due_Date__c != null){
                            //     Integer dueDate = Integer.ValueOf(processNamesVsTaskName.get(t.Task_Type__c).get(subjectName).Due_Date__c );
                            // 	t.Due_Date__c = BusinessHours.add(bh.Id, system.now(), dueDate*60*1000);
                            // }
                           
                        }
                    }
                   
                }
                
                
            }
            
        }
    }
    
    public static void getValidData(List<Task> newList, Map<Id,Task> oldMap, Map<Id, Task> newMap){


        // Task, Case
        // case, New Ooqd 

        Set<Id> caseRecordIdSet = new Set<Id> ();
        Map<Id, Boolean> caseWithNewOoqd = new Map<Id, Boolean> ();
        Map<Id, Boolean> caseWithNewTitleDeed = new Map<Id, Boolean> ();
        List<ContentDocumentLink> contentDocumentLinksList = new List<ContentDocumentLink>();
        Set<Id> caseIdWithNoOoqd = new Set<Id> ();
        Set<Id> caseIdWithNoTitleDeed = new Set<Id> ();

        for(Task t :newList) {
            //added this code to prevent the null pointer exception for flow - (Update Lead on Task Meeting update) Amar Mishra
            String objectApiName;
            if(t.WhatId != null){
                objectApiName = t.WhatId.getSObjectType().getDescribe().getName();
            }else{
                objectApiName = null;
            }
            
            System.debug('objectApiName ==>'+ objectApiName);
            if(objectApiName == 'Case' && oldMap.get(t.id).status != 'Completed' && t.Status == 'Completed'  && t.Subject != null  && (t.Subject.contains('Pending for Oqood Registration on Joint Buyer Addition') || t.Subject.contains('Pending for Oqood Registration on Joint Buyer Deletion'))) {
                caseRecordIdSet.add(t.WhatId);
            }else  if(objectApiName == 'Case' && oldMap.get(t.id).status != 'Completed' && t.Status == 'Completed'  && t.Subject != null  && (t.Subject.contains('Title Deed Confirmation Pending on Joint Buyer Addition') || t.Subject.contains('Title Deed Confirmation Pending on Joint Buyer Deletion'))) {
                caseRecordIdSet.add(t.WhatId);
            }
        }

        if(!caseRecordIdSet.isEmpty()) {
            contentDocumentLinksList = [SELECT Id, ContentDocument.LatestPublishedVersion.Document_Type__c, ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN:caseRecordIdSet  AND ContentDocument.LatestPublishedVersion.Document_Type__c IN ('New Oqood','New Title Deed')];
            System.debug('contentDocumentLinksList ==>'+ JSON.serialize(contentDocumentLinksList));
            for(ContentDocumentLink cdl :contentDocumentLinksList) {

                if(caseWithNewOoqd.containsKey(cdl.LinkedEntityId)) {
                    if(cdl.ContentDocument.LatestPublishedVersion.Document_Type__c == 'New Oqood') {
                        caseWithNewOoqd.put(cdl.LinkedEntityId, true);
                    }
                   
                } else {
                    if(cdl.ContentDocument.LatestPublishedVersion.Document_Type__c == 'New Oqood') {
                        caseWithNewOoqd.put(cdl.LinkedEntityId, true);
                    } else {
                        caseWithNewOoqd.put(cdl.LinkedEntityId, false);
                    }
                  
                }
                if(caseWithNewTitleDeed.containsKey(cdl.LinkedEntityId)) {
                 
                    if(cdl.ContentDocument.LatestPublishedVersion.Document_Type__c == 'New Title Deed') {
                        caseWithNewTitleDeed.put(cdl.LinkedEntityId, true);
                    }
                } else {
                  
                    if(cdl.ContentDocument.LatestPublishedVersion.Document_Type__c == 'New Title Deed') {
                        caseWithNewTitleDeed.put(cdl.LinkedEntityId, true);
                    } else {
                        caseWithNewTitleDeed.put(cdl.LinkedEntityId, false);
                    }
                }
            }
            System.debug('caseWithNewOoqd ==>'+ JSON.serialize(caseWithNewOoqd));
            System.debug('caseWithNewTitleDeed ==>'+ JSON.serialize(caseWithNewTitleDeed));

            for(Id caseId :caseRecordIdSet) {
                if(caseWithNewOoqd.containsKey(caseId)) {
                    if(!caseWithNewOoqd.get(caseId)) caseIdWithNoOoqd.add(caseId);
                } else {
                    caseIdWithNoOoqd.add(caseId);
                }
                if(caseWithNewTitleDeed.containsKey(caseId)) {
                    if(!caseWithNewTitleDeed.get(caseId)) caseIdWithNoTitleDeed.add(caseId);
                } else {
                    caseIdWithNoTitleDeed.add(caseId);
                }
            }
            System.debug('caseIdWithNoOoqd ==>'+ JSON.serialize(caseIdWithNoOoqd));
            System.debug('caseIdWithNoTitleDeed ==>'+ JSON.serialize(caseIdWithNoTitleDeed));

            for(Task taskRec :newList) {
                String objectApiName = taskRec.WhatId.getSObjectType().getDescribe().getName();
                if(objectApiName == 'Case' && caseIdWithNoOoqd.contains(taskRec.WhatId) && (taskRec.Subject.contains('Pending for Oqood Registration on Joint Buyer Addition') || taskRec.Subject.contains('Pending for Oqood Registration on Joint Buyer Deletion'))) {
                    taskRec.addError('Please upload new Oqood document in document section to close the task.');
                }
                 if(objectApiName == 'Case' && caseIdWithNoTitleDeed.contains(taskRec.WhatId) && (taskRec.Subject.contains('Title Deed Confirmation Pending on Joint Buyer Addition') || taskRec.Subject.contains('Title Deed Confirmation Pending on Joint Buyer Deletion'))) {
                    taskRec.addError('Please upload new Title deed document in document section to close the task.');
                }
            }


        }


        
        // List<ContentDocumentLink> contentDocumentLinks = new List<ContentDocumentLink>();
        // Set<Id> taskIds = new Set<Id>();
        // List<Task> filteredList = new List<Task>();
        // Map<Id, Set<Id>> contentDocumentVsFile = new Map<Id,Set<Id>>();
        // Map<Id, String> cdVscontentVersion = new Map<Id,String>();
        // Set<Id> whatIds = new Set<Id>();
        // for(Task t :newList){
            
        //     if(oldMap.get(t.id).status != 'Completed' 
        //        && t.Status == 'Completed'
        //        && t.Subject != null 
        //        && (t.Subject.contains('Pending for Oqood Registration on Joint Buyer Addition')||t.Subject.contains('Pending for Oqood Registration on Joint Buyer Deletion'))){
        //         taskIds.add(t.id);
        //         filteredList.add(t);
        //         whatIds.add(t.WhatId);
        //     }else if(oldMap.get(t.id).status != 'Completed' 
        //              && t.Status == 'Completed' && t.Subject != null 
        //              && (t.Subject.contains('Title Deed Confirmation Pending on Joint Buyer Addition')||t.Subject.contains('Title Deed Confirmation Pending on Joint Buyer Deletion'))){
                
        //         taskIds.add(t.id);
        //         filteredList.add(t);
        //         whatIds.add(t.WhatId);
        //              }
        // }
       
        
        // if(taskIds.size() > 0){
        //     contentDocumentLinks = [SELECT ContentDocumentId,Id,IsDeleted,LinkedEntityId 
        //                             FROM ContentDocumentLink 
        //                             WHERE LinkedEntityId IN :whatIds];
        //     Set<id> contentDocumentIds = new Set<id>();
            
        //     for(ContentDocumentLink document :contentDocumentLinks){
        //         contentDocumentIds.add(document.ContentDocumentId);
                
        //     }
        //      Map<Id,Set<String>> contentDocumentVsDocType = new Map<Id,Set<String>>();
        //     if(contentDocumentIds.size() > 0){
        //         list<contentVersion> contentVersionList = [SELECT id, Document_Type__c,ContentDocumentId  
        //                                                    FROM contentVersion
        //                                                    WHERE ContentDocumentId  In :contentDocumentIds 
        //                                                    AND (Document_Type__c = 'New Oqood' OR Document_Type__c = 'New Title Deed')];
                
                
        //         if(contentVersionList != null && contentVersionList.size() > 0){
        //             if(contentDocumentLinks != null && contentDocumentLinks.size() > 0){
        //                 for(ContentDocumentLink link :contentDocumentLinks ){
        //                     if(contentDocumentVsFile.containsKey(link.LinkedEntityId)){
        //                         Set<Id> contentDocumentLinkSet = contentDocumentVsFile.get(link.LinkedEntityId);
        //                         contentDocumentLinkSet.add(link.ContentDocumentId);
        //                         contentDocumentVsFile.put(link.LinkedEntityId, contentDocumentLinkSet);
                                
        //                     }else{
        //                         contentDocumentVsFile.put(link.LinkedEntityId, new Set<Id>{link.ContentDocumentId});
        //                     }
        //                 }
        //     		}
        //             for(contentVersion cv :contentVersionList){
                       
        //                 cdVscontentVersion.put(cv.ContentDocumentId, cv.Document_Type__c);
        //             }
        //             for(Id linkEntityId :contentDocumentVsFile.keySet()){
        //                 for(Id contentDocumentId :contentDocumentVsFile.get(linkEntityId)){
        //                      if(cdVscontentVersion.containsKey(contentDocumentId) && contentDocumentVsDocType.containsKey(linkEntityId)){
        //                          String docType = cdVscontentVersion.get(contentDocumentId);
        //                          Set<String> docTypes = contentDocumentVsDocType.get(linkEntityId);
        //                          docTypes.add(docType);
        //                          contentDocumentVsDocType.put(linkEntityId, docTypes);
        //                      }else{
        //                          contentDocumentVsDocType.put(linkEntityId, new Set<String>{cdVscontentVersion.get(contentDocumentId)});
        //                      }
        //                 }
        //             }
                       
                     
        //                 }
                        
        //             }
                    
             
        
        // for(Id contentId :contentDocumentVsDocType.KeySet()){
        //     System.debug(contentDocumentVsFile.get(contentId));
        // }  
        // for(Id contentId :cdVscontentVersion.KeySet()){
        //     System.debug(cdVscontentVersion.get(contentId));
        // }  
        
        // for(Task t :filteredList){
            
        //     if(cdVscontentVersion.size() == 0){
        //     	t.addError('Please upload new Oqood document in document section to close the task.');
        // 	}else if(contentDocumentVsDocType.containsKey(t.WhatId) 
        //              && !contentDocumentVsDocType.get(t.WhatId).contains('New Oqood') 
        //              && t.Subject.contains('Pending for Oqood Registration')){
                         
                        
		// 		 t.addError('Please upload new Oqood document in document section to close the task.');
        //     }else if(contentDocumentVsDocType.containsKey(t.WhatId) 
        //             && !contentDocumentVsDocType.get(t.WhatId).contains('New Title Deed') 
        //             && t.Subject.contains('Title Deed Confirmation Pending on')){
        //                 t.addError('Please add the Title Deed document.');  
        //     }
           
                   
        // }
        // }    
        
    }
}