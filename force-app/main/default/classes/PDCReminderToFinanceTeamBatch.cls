public class PDCReminderToFinanceTeamBatch implements Database.Batchable<sObject>, Database.Stateful, Schedulable {
	public Date InvDate = System.today().addDays(5);
    private static final String TEMPLATE_NAME = 'PDC_Reminder_Finance_Team';
	List<Payment_Call_Filter__mdt> paymentMdtDetails = new List<Payment_Call_Filter__mdt>();
	EmailTemplate selectedTemplate;
	Id orgWideEmailAddressId;
	Id pdcReminderQueueId;
	List<String> toEmailAddresses = new List<String>();

	public void execute(SchedulableContext SC) {
        Database.executeBatch(new PDCReminderToFinanceTeamBatch());
    }

	public PDCReminderToFinanceTeamBatch(){
		this.initializeData();
	}

	public void initializeData(){
		this.selectedTemplate = [SELECT Id, HtmlValue FROM EmailTemplate WHERE DeveloperName = :TEMPLATE_NAME LIMIT 1];
		this.paymentMdtDetails = [SELECT Id, Label, Days_Before__c FROM Payment_Call_Filter__mdt WHERE Label = 'PDC Reminder Finance Team' LIMIT 1];
		List<OrgWideEmailAddress> oweas = [SELECT Id, DisplayName, Address FROM OrgWideEmailAddress LIMIT 1];
		if (oweas.size() > 0 ) {
			this.orgWideEmailAddressId = oweas[0].Id;
		}

		List<Group> pdcReminderQueue = new List<Group>();
		pdcReminderQueue = [SELECT Id, (SELECT UserOrGroupId, UserOrGroup.Email FROM GroupMembers) FROM Group WHERE Type = 'Queue' AND Group.Name = 'PDC Reminder Finance Team Queue' LIMIT 1];

		if(!pdcReminderQueue.isEmpty()){
			this.pdcReminderQueueId = pdcReminderQueue[0].Id;
			//List<GroupMember> queueMembers = [SELECT UserOrGroupId, UserOrGroup.Email FROM GroupMember WHERE Group.Name = 'PDC Reminder Finance Team Queue'];
			for( GroupMember queueMember : pdcReminderQueue[0].GroupMembers){
				this.toEmailAddresses.add(queueMember.UserOrGroup.Email);
			}
		}
		
	}

    public Database.QueryLocator start(Database.BatchableContext BC){
		System.debug('RN Inside start');
        System.debug('RN paymentMdtDetails '+this.paymentMdtDetails);
		Date nextDate ;
		String filter;
		if(!this.paymentMdtDetails.isEmpty()){
            Integer daysBefore = (Integer)this.paymentMdtDetails[0].Days_Before__c;
            System.debug('Inside daysBefore '+daysBefore);
            if(daysBefore != null && daysBefore > 0){
                nextDate = System.today().addDays(daysBefore);
            }
        }
        if ( nextDate != null) {
            filter = ' AND Cheque_Date__c = :nextDate';
        } else {
            filter = ' AND Cheque_Date__c = :InvDate';
        }

		String query = 'SELECT Id, Name,OwnerId, Cheque_Date__c, Bank_Name__c, Bounce_Reason__c, Cheque__c, Cheque_Amount__c, Customer_Unit__c,'+
						'Inventory_cheque_status__c, Is_Notified_To_Finance_Team__c FROM PDC__c WHERE Is_Notified_To_Finance_Team__c = false';

		if (String.isNotBlank(filter)) {
            query += filter;
        }
        System.debug('RN Inside Start query '+query);
        return Database.getQueryLocator(query);  
	}

	public void execute(Database.BatchableContext BC, List<PDC__c> pdcList){
        System.debug('Inside Execute');
        System.debug('pdcList'+ pdcList);
		try {
		
			System.debug('RN orgWideEmailAddressId'+ this.orgWideEmailAddressId);
			System.debug('RN pdcReminderQueueId'+ this.pdcReminderQueueId);
			String ccEmailsLabel = System.Label.PDC_Reminder_Emails;
				List<String> ccAddresses = new List<String>();
				if(String.isNotBlank(ccEmailsLabel)) {
					ccAddresses = ccEmailsLabel.split(',');
				}
			System.debug('RN ccAddresses'+ ccAddresses);
			List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
			List<PDC__c> pdcsToUpdate = new List<PDC__c>();
            
            for(PDC__c pdc : pdcList) {
					String contentValue = this.selectedTemplate.HtmlValue;
					String formattedChequeDate = '';
					if(pdc.Cheque_Date__c != null) {
						Datetime dueDateTime = DateTime.newInstance(pdc.Cheque_Date__c.year(), pdc.Cheque_Date__c.month(), pdc.Cheque_Date__c.day());
						formattedChequeDate = dueDateTime.format('dd') + '-' + dueDateTime.format('MMMM').left(3).toUpperCase() + '-' + dueDateTime.format('yyyy');
					} 
					System.debug('RN formattedChequeDate'+ formattedChequeDate);
					System.debug('RN contentValue before '+ contentValue);
					contentValue = contentValue.replace('{{PDCName}}', pdc.Name);
					contentValue = contentValue.replace('{{ChequeDate}}', formattedChequeDate);
					System.debug('contentValue after '+ contentValue);
                    if(contentValue != null) {
                        Messaging.SingleEmailMessage email = createEmail(pdc, contentValue, ccAddresses, this.orgWideEmailAddressId, this.toEmailAddresses);
                        if(email != null) {
                            emailsToSend.add(email);
							pdc.Is_Notified_To_Finance_Team__c = true;
							//pdc.OwnerId = this.pdcReminderQueueId;
							pdcsToUpdate.add(pdc);
                        }
                    }
            }
            System.debug('RN emailsToSend '+ emailsToSend);
			System.debug('RN pdcsToUpdate '+ pdcsToUpdate);
            if(!emailsToSend.isEmpty()) {
                //Messaging.sendEmail(emailsToSend); //Disabled_Email_Activity - 01/08/2025
            }
            if(!pdcsToUpdate.isEmpty()) {
                update pdcsToUpdate;
            }
		}catch(Exception e) {
            System.debug('RN Error in PDCReminderToFinanceTeamBatch: ' + e.getMessage());
        }

	}

	 public void finish(Database.BatchableContext BC){
		System.debug('RN Inside finish');
    }

	private Messaging.SingleEmailMessage createEmail(PDC__c pdc, String htmlBody, List<String> ccAddresses, Id orgWideEmailAddressId, List<String> toEmailAddresses) {
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setHtmlBody(htmlBody);
        mail.setSubject('PDC Reminder For- ' + pdc.Name);
        //mail.setToAddresses(new String[]{'rohit.nimase1990@gmail.com'});
        
		if(!toEmailAddresses.isEmpty()) {
            mail.setToAddresses(toEmailAddresses);
        }

        if(!ccAddresses.isEmpty()) {
            mail.setCcAddresses(ccAddresses);
        }
        
		if (orgWideEmailAddressId != null) {
			mail.setOrgWideEmailAddressId(orgWideEmailAddressId);
		}
        mail.setSaveAsActivity(true);
        
        return mail;
    }
}