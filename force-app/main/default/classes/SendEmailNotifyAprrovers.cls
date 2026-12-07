public class SendEmailNotifyAprrovers {

    public static void SendEmailToAprrovers(Map<Id, Id> invIdToActorIdMap) {
        List<Inventory__c> lstInv = [
            SELECT Id, Name, Project__c, Project__r.Name, Owner.Id, Owner.Name
            FROM Inventory__c
            WHERE Id IN :invIdToActorIdMap.keySet()
        ];

        Map<Id, Map<Id, List<Inventory__c>>> mapUserToProjInvs = new Map<Id, Map<Id, List<Inventory__c>>>();

        for (Inventory__c inv : lstInv) {
            Id actorId = invIdToActorIdMap.get(inv.Id);

            if (!mapUserToProjInvs.containsKey(actorId)) {
                mapUserToProjInvs.put(actorId, new Map<Id, List<Inventory__c>>());
            }

            Map<Id, List<Inventory__c>> innerMap = mapUserToProjInvs.get(actorId);

            if (!innerMap.containsKey(inv.Project__c)) {
                innerMap.put(inv.Project__c, new List<Inventory__c>());
            }
            innerMap.get(inv.Project__c).add(inv);
        }

        EmailTemplate eml = [
            SELECT Id, Subject, IsActive, DeveloperName, Name, HtmlValue, Body
            FROM EmailTemplate
            WHERE DeveloperName = 'EmailForInvApproval'
            LIMIT 1
        ];

        List<Messaging.SingleEmailMessage> lstMail = new List<Messaging.SingleEmailMessage>();

        for (Id actorId : mapUserToProjInvs.keySet()) {
            Map<Id, List<Inventory__c>> innerMap = mapUserToProjInvs.get(actorId);
            User actor = [SELECT Id, Name, Email FROM User WHERE Id = :actorId LIMIT 1];

            for (Id projId : innerMap.keySet()) {
                String mailBody = eml.HtmlValue;
                mailBody = mailBody.replace('{!userName}', actor.Name);
                mailBody = mailBody.replace('{!userId}', actorId);
                if( innerMap.containsKey(projId) && innerMap.get(projId).size() > 0  && innerMap.get(projId)[0].Project__r.Name != null){
                   
                mailBody = mailBody.replace('{!projName}', innerMap.get(projId)[0].Project__r.Name);}

                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(new String[] {actor.Email});
                mail.setSubject(eml.Subject);
                mail.setHTMLBody(mailBody);
                lstMail.add(mail);
            }
        }

        if (!lstMail.isEmpty()) {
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
                String[] toAddresses = new String[]{innerMap.get(projId)[0].Owner.Email};
                    mail.setToAddresses(toAddresses);
                mail.setSubject(eml.Subject);
                mail.setHTMLBody(mailBody);
                lstMail.add(mail);
                System.debug('Check email accRej '+innerMap.get(projId)[0].Owner.Email);
            }
        }
        
         if(lstMail.size() > 0){
             //Messaging.sendEmail(lstMail); //Disabled_Email_Activity - 01/08/2025
        }
        System.debug('Email Sent cool > '+lstMail.size());

    }
}