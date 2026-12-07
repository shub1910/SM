/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : EmailMessageHandler
 * Author          : pruthvi
 * Created Date    : Jan 25, 2026
 * Last Modified By: pruthvi
 * Last Modified On: Jan 25, 2026
 * Description     : 
 *  Bitrix-23950
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Jan 26, 2026  │ pruthvi   │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */
public class EmailMessageHandler {

    private static Id businessHoursId;
        static { List<BusinessHours>  bhList = [ SELECT Id FROM BusinessHours WHERE Name = 'Email-Case-BH' LIMIT 1]; 
        if (!bhList.isEmpty()) {
        businessHoursId = bhList[0].Id;
           }
    }

    public static void handleAfterInsert(List<EmailMessage> newEmails) {
        
        Set<Id> caseIds = new Set<Id>();
        for (EmailMessage em : newEmails) {
            if (em.ParentId != null && em.ParentId.getSObjectType() == Case.SObjectType) {
                caseIds.add(em.ParentId);
            }
        }
        if (caseIds.isEmpty()) return;

        Map<Id, Case> caseMap = new Map<Id, Case>(
            [SELECT Id, Status, OwnerId,LastModifiedDate,
                RecordType.DeveloperName,
                Recipient_Email_Addresses__c, 
                CC_Recipients__c, 
                SuppliedEmail,
                Email_Received_At__c, 
                Email_Direction__c,
                Last_Email_Direction__c, 
                Sender_Email_Domain__c,
                First_Response_Time__c,
                Last_Response_Time__c,
                Executive_Reply_Count__c,
                Customer_Reply_Count__c,
                Reopen_Count__c,
                Email_Template_Used__c
             FROM Case
             WHERE Id IN :caseIds AND Origin = 'Email']
        );

        Map<Id, Integer> inboundEmailCounts = getInboundEmailCounts(caseIds);

        Map<String, Id> queueMap = new Map<String, Id>();
        for (Group g : [
            SELECT Id, DeveloperName 
            FROM Group 
            WHERE Type = 'Queue' 
            AND DeveloperName IN ('CRM_Email_Queue', 'Collections_Email_Queue')
        ]) {
            queueMap.put(g.DeveloperName, g.Id);
        }
        Set<Id> queueOwnerIds = new Set<Id>(queueMap.values());

        Set<Id> creatorIds = new Set<Id>();
        for (EmailMessage emRec : newEmails) {
            if (emRec.CreatedById != null) {
                creatorIds.add(emRec.CreatedById);
            }
        }

        Map<Id, User> userMap = creatorIds.isEmpty()
            ? new Map<Id, User>()
            : new Map<Id, User>([
                SELECT Id, UserType
                FROM User
                WHERE Id IN :creatorIds
            ]);


        List<Case> casesToUpdate = new List<Case>();
        List<Case> casesToInsert = new List<Case>();

        for (EmailMessage em : newEmails) {
            if (!caseMap.containsKey(em.ParentId)) continue;

            Case c = caseMap.get(em.ParentId);
            Boolean changed = false;
                if (
                    em.Incoming &&
                    c.Status == 'Closed' &&
                    em.MessageDate != null
                   ) 
               
                   { Boolean isFromOriginalCustomer =
                    em.FromAddress != null &&
                    c.SuppliedEmail != null &&
                    em.FromAddress.equalsIgnoreCase(c.SuppliedEmail);

                if (isFromOriginalCustomer) {

                    Case newCase = new Case();
                    newCase.Subject = em.Subject;
                    newCase.Description = em.TextBody;
                    newCase.SuppliedEmail = em.FromAddress;
                    newCase.RecordTypeId = c.RecordTypeId;
                    newCase.Origin = 'Email';
                    newCase.Status = 'Open';
                    newCase.OwnerId = c.OwnerId;
                    newCase.Previous_Case__c = c.Id;

                    casesToInsert.add(newCase);

                    continue;
                }
            }

            if (em.Incoming) {

                Integer inboundCount = inboundEmailCounts.containsKey(c.Id) ? inboundEmailCounts.get(c.Id) : 0;

                if (inboundCount != null && inboundCount == 1) {

                    c.Sender_Email_Domain__c = 
                        em.FromAddress != null ? extractDomain(em.FromAddress) : null;

                    c.Recipient_Email_Addresses__c = em.ToAddress;
                    c.CC_Recipients__c = em.CcAddress;

                    changed = true;
                }
            }

            Boolean isSystemGenerated = false;
            if (userMap.containsKey(em.CreatedById)) {
                isSystemGenerated = (userMap.get(em.CreatedById).UserType != 'Standard');
            }

            if (
                em.Incoming == false &&
                !isSystemGenerated &&
                c.RecordType != null &&
                (
                    c.RecordType.DeveloperName == 'CRM_Email' ||
                    c.RecordType.DeveloperName == 'Collections_Email'
                )
            ) {

                if (c.First_Response_Time__c == null) {
                        c.First_Response_Time__c = em.MessageDate;

                        if (businessHoursId != null && c.Email_Received_At__c != null) {

                            Long diffMillis = BusinessHours.diff(
                                businessHoursId,
                                c.Email_Received_At__c,
                                c.First_Response_Time__c
                            );

                            if (diffMillis != null && diffMillis >= 0) {
                                Decimal diffHours = Decimal.valueOf(diffMillis) / (1000 * 60 * 60);
                                c.First_Response_Business_Hours__c = diffHours.setScale(2);
                            }
                        }
                    }

                c.Last_Response_Time__c = em.MessageDate;

                c.Executive_Reply_Count__c =
                    (c.Executive_Reply_Count__c == null)
                    ? 1
                    : c.Executive_Reply_Count__c + 1;

                
                if (c.Status != 'Closed') {
                    c.Status = 'Awaiting Customer Response';
                }

                changed = true;
            }
            c.Last_Email_Direction__c = em.Incoming ? 'Inbound' : 'Outbound';
            if (em.Incoming) {

                if (c.Email_Direction__c == null) {
                        c.Email_Direction__c = 'Inbound';
                        changed = true;
                    }

                if (c.Email_Received_At__c != null) {
                    c.Customer_Reply_Count__c =
                    (c.Customer_Reply_Count__c == null)
                    ? 1
                    : c.Customer_Reply_Count__c + 1;
                }
               if (em.MessageDate != null && c.Email_Received_At__c == null) {
                c.Email_Received_At__c = em.MessageDate;
                changed = true;
                  }

                Integer inboundCount = inboundEmailCounts.get(c.Id);

                Boolean isFromOriginalCustomer = 
                    em.FromAddress != null && c.SuppliedEmail != null &&
                    em.FromAddress.equalsIgnoreCase(c.SuppliedEmail);

                if (
                    c.Status == 'Completed' &&
                    em.MessageDate != null &&
                    (System.now().getTime() - c.LastModifiedDate.getTime()) <= 7 * 24 * 60 * 60 * 1000 &&
                    isFromOriginalCustomer
                ) {
                    c.Reopen_Count__c =
                    (c.Reopen_Count__c == null)
                    ? 1
                    : c.Reopen_Count__c + 1;
                        
                    c.Status = 'Reopened';
                    changed = true;
                } else if (
                    (c.Status == 'Open' || c.Status == 'In Progress'||c.status == 'Awaiting Customer Response') &&
                    c.Status != 'Customer Followed up' &&
                    inboundCount != null && inboundCount > 1 &&
                    isFromOriginalCustomer
                ) {
                    c.Status = 'Customer Followed up';
                    changed = true;
                }
            }
            if (!queueOwnerIds.contains(c.OwnerId) &&
                (String.isBlank(c.Status) || c.Status == 'Open')) {
                c.Status = 'In Progress';
                changed = true;
            }
            if (c.Last_Response_Time__c != null && c.Email_Received_At__c != null) {

                Long millis = c.Last_Response_Time__c.getTime() - c.Email_Received_At__c.getTime();

                if (millis >= 0) {
                    Decimal ageHours = Decimal.valueOf(millis) / (1000 * 60 * 60);
                    c.Age_Since_Last_Response__c = ageHours.setScale(2);
                    changed = true;
                }
            }

            if (changed) {
                casesToUpdate.add(c);
            }
        }

        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate;
        }
        if (!casesToInsert.isEmpty()) {
            Database.DMLOptions dmlOpts = new Database.DMLOptions();
            dmlOpts.assignmentRuleHeader.useDefaultRule = true;

            for (Case c : casesToInsert) {
                c.setOptions(dmlOpts);
            }

            insert casesToInsert;

            Map<Id, Id> oldToNewCaseMap = new Map<Id, Id>();
            for (Case newC : casesToInsert) {
                if (newC.Previous_Case__c != null) {
                    oldToNewCaseMap.put(newC.Previous_Case__c, newC.Id);
                }
            }
            List<EmailMessage> emailsToUpdate = new List<EmailMessage>();
            for (EmailMessage em : newEmails) {
                if (oldToNewCaseMap.containsKey(em.ParentId)) {
                    EmailMessage clonedEmail = em.clone(false, true, false, false);
                    clonedEmail.ParentId = oldToNewCaseMap.get(em.ParentId);
                    emailsToUpdate.add(clonedEmail);
                }
            }
            if (!emailsToUpdate.isEmpty()) {
        insert emailsToUpdate;
        }
    }
  }

    private static String extractDomain(String email) {
        if (String.isBlank(email) || !email.contains('@')) return null;
        return email.substringAfter('@').toLowerCase();
    }

    private static Map<Id, Integer> getInboundEmailCounts(Set<Id> caseIds) {
        Map<Id, Integer> result = new Map<Id, Integer>();
        for (Id id : caseIds) result.put(id, 0);
        for (AggregateResult ar : [
            SELECT ParentId, COUNT(Id) EmailCount
            FROM EmailMessage
            WHERE ParentId IN :caseIds AND Incoming = true
            GROUP BY ParentId
        ]) {
            result.put((Id) ar.get('ParentId'), (Integer) ar.get('EmailCount'));
        }
        return result;
    }
}