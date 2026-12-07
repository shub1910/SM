public without sharing class EmailLoggerHelper {

    public class EmaiLogWrapper {
        public String parentId { get; set; }
        public String terminationNoticeId{ get; set; }
        public EmailMessage messagedata { get; set; }
        public List<Attachment> mailAttachment { get; set; }

        public EmaiLogWrapper() {
            mailAttachment = new List<Attachment>();
        }
    }

    // Convert SingleEmailMessage + attachments into a wrapper
    public static EmaiLogWrapper getEmailLog(String recordId, Messaging.SingleEmailMessage mail, List<Messaging.EmailFileAttachment> attachments) {
        EmaiLogWrapper wrapper = new EmaiLogWrapper();
        wrapper.parentId = recordId;
        Id recId = (Id)recordId;
        EmailMessage em = new EmailMessage();
        em.Subject = mail.getSubject();
        em.HtmlBody = mail.getHtmlBody();
        em.TextBody = mail.getPlainTextBody();
        em.FromAddress = UserInfo.getUserEmail();
        em.ToAddress = (mail.getToAddresses() != null) ? String.join(mail.getToAddresses(), ';') : null;
        em.CcAddress = (mail.getCcAddresses() != null) ? String.join(mail.getCcAddresses(), ';') : null;
        em.BccAddress = (mail.getBccAddresses() != null) ? String.join(mail.getBccAddresses(), ';') : null;
        em.Status = '3';
        String apiName = recId.getSObjectType().getDescribe().getName();
        Set<String> jncObjectNames = new Set<String> {'Customer_Unit__c'};
        if(jncObjectNames.contains(apiName)) {
            if(apiName.equalsIgnoreCase('Customer_Unit__c')) {
                em.Customer_Unit__c = recordId;
            }
        } else {
            em.RelatedToId = recordId;
        }
        em.Incoming = false;
        em.MessageDate = System.now();

        wrapper.messagedata = em;

        if (attachments != null) {
            for (Messaging.EmailFileAttachment efa : attachments) {
                Attachment att = new Attachment();
                att.Name = efa.getFileName();
                att.Body = efa.getBody();
                wrapper.mailAttachment.add(att);
            }
        }

        return wrapper;
    }

    // Insert emails and attachments based on parentId, using a single list of wrappers
    public static void createEmailLogs(List<EmaiLogWrapper> wrappers) {
        try {
            if (wrappers == null || wrappers.isEmpty()) return;

            // Insert all EmailMessages
            List<EmailMessage> emailsToInsert = new List<EmailMessage>();
            for (EmaiLogWrapper w : wrappers) {
                  if (String.isNotEmpty(w.terminationNoticeId)) {
                    // Assuming API name is Termination_Notice__c on EmailMessage
                    w.messagedata.Termination_Notice__c = w.terminationNoticeId; 
                }
               
                emailsToInsert.add(w.messagedata);
            }
            insert emailsToInsert;

            // Map parentId -> EmailMessage.Id
            Map<String, Id> parentIdToEmailId = new Map<String, Id>();
            for (EmailMessage em : emailsToInsert) {

                 String apiName;

                 if (em.RelatedToId != null) {
                     apiName = em.RelatedToId.getSObjectType().getDescribe().getName();
                 }

                 if(em.Customer_Unit__c != null){
                     apiName = em.Customer_Unit__c.getSObjectType().getDescribe().getName();
                  }

                if(apiName.equalsIgnoreCase('Customer_Unit__c')) {
                   parentIdToEmailId.put(em.Customer_Unit__c, em.Id);
                }else{
                    parentIdToEmailId.put(em.RelatedToId, em.Id);
                }

            }

            // Prepare attachments
            List<Attachment> allAttachments = new List<Attachment>();
            for (EmaiLogWrapper w : wrappers) {
                if (w.mailAttachment != null && !w.mailAttachment.isEmpty() && parentIdToEmailId.containsKey(w.parentId)) {
                    Id emailId = parentIdToEmailId.get(w.parentId);
                    for (Attachment att : w.mailAttachment) {
                        att.ParentId = emailId;
                        allAttachments.add(att);
                    }
                }
            }

            if (!allAttachments.isEmpty()) insert allAttachments;

        } catch (Exception e) {
            System.debug('### Email Logs insertion failed: ' + e.getMessage());
        }
    }
}