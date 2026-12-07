public class SendEmailNotificationToAprrovers {

    public static void sendEmailToInvApprovers(Set<Id> setInvId){
        List<Inventory__c> lstInv = [Select Id, Name, Project__c, Project__r.Name, Next_Approver__c, Next_Approver__r.Email,
                                     Next_Approver__r.Name
                                     from Inventory__c where Id in :setInvId];
        
        Map<Id, Map<Id, List<Inventory__c>>> mapUserToProjInvs = new Map<Id, Map<Id, List<Inventory__c>>>();
        
      
        List<Messaging.SingleEmailMessage> lstMail = new List<Messaging.SingleEmailMessage>();
        
        for(Inventory__c inv : lstInv){
            
            if(inv.Next_Approver__c != null){
                
                if(!mapUserToProjInvs.containsKey(inv.Next_Approver__c)){
                    mapUserToProjInvs.put(inv.Next_Approver__c, new Map<Id, List<Inventory__c>>());
                }
                
                Map<Id, List<Inventory__c>> innerMap = mapUserToProjInvs.get(inv.Next_Approver__c);
                
                if(!innerMap.containsKey(inv.Project__c)){
                    innerMap.put(inv.Project__c, new List<Inventory__c>());
                }
                innerMap.get(inv.Project__c).add(inv);
            }
        }
        
        EmailTemplate eml = [SELECT Id, Subject, IsActive, DeveloperName, Name, HtmlValue, Body FROM EmailTemplate
                             where DeveloperName = 'EmailForInvApproval' limit 1][0];
        
        
        for(Id uId : mapUserToProjInvs.keySet()){
            Map<Id, List<Inventory__c>> innerMap = mapUserToProjInvs.get(uId);
            for(Id projId : innerMap.keySet()){
                System.debug('Check proj Id '+projId);
                String mailBody = eml.HtmlValue;//'Hi ' + innerMap.get(projId)[0].Next_Approver__r.Name +' your approval need for Inventories of Project ' + innerMap.get(projId)[0].Project__r.Name ;
                mailBody = mailBody.replace('{!userName}', innerMap.get(projId)[0].Next_Approver__r.Name);
                mailBody = mailBody.replace('{!userId}', uId);
                mailBody = mailBody.replace('{!projId}', projId);
                 mailBody = mailBody.replace('{!projName}', innerMap.get(projId)[0].Project__r.Name);
              
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                String[] toAddresses = new String[] {innerMap.get(projId)[0].Next_Approver__r.Email};
                    mail.setToAddresses(toAddresses);
                mail.setSubject(eml.Subject);
                mail.setHTMLBody(mailBody);
                lstMail.add(mail);
                
            }
        }
        
         if(lstMail.size() > 0){
             //Messaging.sendEmail(lstMail); //Disabled_Email_Activity - 01/08/2025
        }
        
        
    }
    
    public static void sendEmailForAppRejToRecOwner(Set<Id> setIds, String action){
        List<Inventory__c> lstInv = [Select Id, Name, Project__c, Project__r.Name, Next_Approver__c, Next_Approver__r.Email,
                                     Next_Approver__r.Name, Owner.Id, Owner.Name, Owner.Email
                                     from Inventory__c where Id in :setIds];
        
        Map<Id, Map<Id, List<Inventory__c>>> mapUserToProjInvs = new Map<Id, Map<Id, List<Inventory__c>>>();
        
        for(Inventory__c inv : lstInv){
            
            if(!mapUserToProjInvs.containsKey(inv.Owner.Id)){
                mapUserToProjInvs.put(inv.Owner.Id, new Map<Id, List<Inventory__c>>());
            }
            
            Map<Id, List<Inventory__c>> innerMap = mapUserToProjInvs.get(inv.Owner.Id);
            
            if(!innerMap.containsKey(inv.Project__c)){
                innerMap.put(inv.Project__c, new List<Inventory__c>());
            }
            innerMap.get(inv.Project__c).add(inv);
            
        }
        
        EmailTemplate eml ;
        
        if(action == 'Approval'){
            eml = [SELECT Id, Subject, IsActive, DeveloperName, Name, HtmlValue, Body FROM EmailTemplate
                             where DeveloperName = 'EmailForInvApprovalToRecOwner' limit 1][0];
        }else if(action == 'Rejection'){
            eml = [SELECT Id, Subject, IsActive, DeveloperName, Name, HtmlValue, Body FROM EmailTemplate
                             where DeveloperName = 'EmailForInvRejectedToRecOwner' limit 1][0];
        }
        
        List<Messaging.SingleEmailMessage> lstMail = new List<Messaging.SingleEmailMessage>();
        System.debug('Check email accRej ');
        
        for(Id uId : mapUserToProjInvs.keySet()){
            System.debug('>>>>> ');
            Map<Id, List<Inventory__c>> innerMap = mapUserToProjInvs.get(uId);
            for(Id projId : innerMap.keySet()){
                System.debug('Check proj Id '+projId);
                String mailBody = eml.HtmlValue;
                mailBody = mailBody.replace('{!userName}', innerMap.get(projId)[0].Owner.Name);
                mailBody = mailBody.replace('{!userId}', uId);
                 mailBody = mailBody.replace('{!projName}', innerMap.get(projId)[0].Project__r.Name);
              
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                String[] toAddresses = new String[]{innerMap.get(projId)[0].Owner.Email};//{'amay.sharma@infobeans.com'};// 
                    mail.setToAddresses(toAddresses);
                mail.setSubject(eml.Subject);
                mail.setHTMLBody(mailBody);
                lstMail.add(mail);
                System.debug('Check email accRej '+innerMap.get(projId)[0].Owner.Email);
            }
        }
        
         if(lstMail.size() > 0){
             //Messaging.sendEmail(lstMail);  //Disabled_Email_Activity - 01/08/2025
        }
        System.debug('Email Sent cool > '+lstMail.size());

    }
    
}