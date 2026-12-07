/**
 * Createdby: Jay
 * Description: to sent reminder email to customer for payment of overdue Invoice under SalesBooking
 * Date: 21-May-2025
 */
global class PaymentReminderSB_Batch implements Database.Batchable<sObject>, Schedulable {
    
    private static final String  SOFT_REMINDER_TEMPLATE = 'Payment_Reminder_Soft';
    private static final String DP_REMINDER_TEMPLATE = 'Payment_Reminder_DP';
    public static OrgWideEmailAddress owea = new OrgWideEmailAddress();
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        List<String> statusLst = new List<String>{'Open','Partially Paid' };
        String query =  ' select id ,name, Deal_Submission_Date__c , '+
            ' (select id, BalanceToPay__c,Invoice_Description__c, Invoice_Status__c ,Invoice_Due_Date__c from Invoices__r where Invoice_Status__c IN:statusLst and BalanceToPay__c >0 and Invoice_Due_Date__c <TODAY and Invoice_Category__c =\'Actual\'  ),'+
            ' (select id,name,Account__r.Email_Address__c,Account__r.Mobile_Number__c,Account__r.Mobile_Country_Code__c,Account__r.Name,Project__r.Name,Project__r.Address_1__c,Project__r.Address_Line_2__c from Customer_Units__r) from Sales_Booking__c  where Flag_for_script__c =true ';
        System.debug('query==>'+query);
         return Database.getQueryLocator(query);
    }
    
    
    global void execute(Database.BatchableContext BC, List<Sales_Booking__c> scope) {
        mainMethod(scope);
    }
    
    
    global void finish(Database.BatchableContext BC) {}
    
    public static void mainMethod(List<Sales_Booking__c> sbLst){
        //SendReminderMethod(sbLst, null);
        SendReminderMethod(sbLst,'Payment_Reminder_Soft');
    }
        
    public static void SendReminderMethod(List<Sales_Booking__c> sbLst, String templateNameProvided){
        
        decimal balance;
        decimal dpBalance;

        map<String,Decimal> sbBalanceTopayMAp = new map<String,Decimal>();
        map<String,Decimal> sbDPBalanceTopayMAp = new map<String,Decimal>();
        map<String,Sales_Booking__c> sbMAp = new map<String,Sales_Booking__c>();

        owea = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress WHERE DisplayName='Samana No Reply'];

        for(Sales_Booking__c sb: sbLst){
            balance = 0;
            dpBalance=0;
            for(Invoice__c iv: sb.Invoices__r){
            
                if(iv.Invoice_Status__c!='Paid'){
                    
                	 if(iv.Invoice_Description__c.contains('DP') || iv.Invoice_Description__c.contains('Down') || iv.Invoice_Description__c.contains('Registration Fees') || iv.Invoice_Description__c.contains('Oqood') || iv.Invoice_Description__c.contains('Admin') || iv.Invoice_Description__c.contains('Administration') ){  
                     	dpBalance += iv.BalanceToPay__c;
                     }
                    balance += iv.BalanceToPay__c;
                }
            }
            
            if(balance>0){
                sbMAp.put(sb.name,sb);
                sbBalanceTopayMAp.put(sb.name,balance);
                sbDPBalanceTopayMAp.put(sb.name,dpBalance);
            }
        }
        
        for(String sbname: sbBalanceTopayMAp.keyset()){
            system.debug(sbname +'=>'+sbBalanceTopayMAp.get(sbname));
        }
        
        //===============
        
        // Get both email templates
        Map<String, EmailTemplate> templates = new Map<String, EmailTemplate>();
        for(EmailTemplate template : [SELECT Id, DeveloperName, HtmlValue 
                                       FROM EmailTemplate 
                                       WHERE DeveloperName IN (:SOFT_REMINDER_TEMPLATE, :DP_REMINDER_TEMPLATE)]) {
            templates.put(template.DeveloperName, template);
        }
        
        // Get CC email addresses from custom label
        String ccEmailsLabel = System.Label.Payment_Reminder_SB_Label;
        List<String> ccAddresses = new List<String>();
        if(String.isNotBlank(ccEmailsLabel)) {
            ccAddresses = ccEmailsLabel.split(',');
            for(Integer i = 0; i < ccAddresses.size(); i++) {
                ccAddresses[i] = ccAddresses[i].trim();
            }
        }
        
        System.debug('ccAddresses==>'+ccAddresses);
        
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<Sales_Booking__c> SB_ToUpdate = new List<Sales_Booking__c>();
        
        for(Sales_Booking__c sb : sbMAp.values()) {
            // if(shouldSendReminder(inv)) {
                // Select template based on due date
                String templateName;
                if(templateNameProvided!=null)
                    templateName = templateNameProvided;
                else
                    templateName = selectTemplateName(sb.Invoices__r);
                
                System.debug('templateName==>'+templateName);

                EmailTemplate selectedTemplate = templates.get(templateName);
                
                System.debug('selectedTemplate==>'+selectedTemplate);
                
                if(selectedTemplate != null) {
                    String contentValue = createEmailContent(selectedTemplate.HtmlValue, sb, sb.Customer_Units__r);                    
                    system.debug('String.valueOf(sbBalanceTopayMAp.get(sb.name))>>'+String.valueOf(sbBalanceTopayMAp.get(sb.name)));
                    system.debug('String.valueOf(sbDPBalanceTopayMAp.get(sb.name))>>'+String.valueOf(sbDPBalanceTopayMAp.get(sb.name)) );
                    
                    if(templateName=='Payment_Reminder_Soft')
                        contentValue = contentValue.replace('{{PaymentAmount}}', ' AED '+String.valueOf(sbBalanceTopayMAp.get(sb.name)));
                    else
                        contentValue = contentValue.replace('{{PaymentAmount}}', ' AED '+String.valueOf(sbDPBalanceTopayMAp.get(sb.name) ));
                    
                    
                    System.debug('contentValue==>'+contentValue);
                    if(contentValue != null) {
                        Messaging.SingleEmailMessage email = createEmail(sb.Customer_Units__r, contentValue, ccAddresses,templateName);
                        if(email != null) {
                            emailsToSend.add(email);
                            sb.Flag_for_script__c=false;
                            SB_ToUpdate.add(sb);
                        }
                    }
                }
            // }
        }
        
        System.debug('emailsToSend==>'+emailsToSend);
        System.debug('SB_ToUpdate==>'+SB_ToUpdate);
        
        if(!emailsToSend.isEmpty()) {
            //Messaging.sendEmail(emailsToSend); //Disabled_Email_Activity - 01/08/2025
        }
        
        if(!SB_ToUpdate.isEmpty()) {
            update SB_ToUpdate;
        }
        
    }
    
    
    public static String selectTemplateName(List<Invoice__c> invLst) {
        String template = SOFT_REMINDER_TEMPLATE;

        for(Invoice__c iv: invLst ){    
            if(iv.Invoice_Description__c.contains('DP') || iv.Invoice_Description__c.contains('Down') || iv.Invoice_Description__c.contains('Registration Fees') || iv.Invoice_Description__c.contains('Oqood') || iv.Invoice_Description__c.contains('Admin') || iv.Invoice_Description__c.contains('Administration') ){  
            	template = DP_REMINDER_TEMPLATE;
            }
        }

        return template;
    }
    
    public static String createEmailContent(String templateContent, Sales_Booking__c sb,Customer_Unit__c cu) {
        String contentValue = templateContent;
        system.debug('contentValue>>'+contentValue);
        
        Date DpDueDate;
        for(Invoice__c iv: sb.Invoices__r){
            if(iv.Invoice_Description__c.contains('DP') || iv.Invoice_Description__c.contains('Down')){
                 DpDueDate=iv.Invoice_Due_Date__c;
            }   
        }
        
        // Replace merge fields according to template format
        Map<String, String> replacements = new Map<String, String>{
            '{{DateToday}}' => String.valueOf(Date.today()),
            '{{ReservationDate}}' => sb.Deal_Submission_Date__c!=null?String.valueOf(sb.Deal_Submission_Date__c):'',
            
            '{{PhoneNumber}}' => cu.Account__r.Mobile_Number__c != null ?
                cu.Account__r.Mobile_Country_Code__c +'-'+cu.Account__r.Mobile_Number__c : '',
            '{{EmailAddress}}' => cu.Account__r.Email_Address__c != null ?
                cu.Account__r.Email_Address__c : '',
            
            '{{DueDate}}' =>  String.valueOf(Date.today().addDays(7)),
            '{{DpDueDate}}' =>  DpDueDate!=null?String.valueOf(DpDueDate):' ',
            
            '{{CustomerName}}' => cu.Account__r.Name != null ?
                cu.Account__r.Name : '',
            
           // '{{PaymentAmount}}' => String.valueOf((10000).setScale(2)) ,
           // '{{PaymentAmount}}' => String.valueOf(10000) ,
            
            '{{UnitNumber}}' => cu.Name != null ?cu.Name : '',
            
            '{{ProjectName}}' => cu.Project__r.Name != null ? cu.Project__r.Name : '',
                
            '{{Projectddress}}' => cu.Project__r.Address_1__c != null ?
                cu.Project__r.Address_1__c+ ', ' + cu.Project__r.Address_Line_2__c :''

        };       
       

        // Perform all replacements
        for(String key : replacements.keySet()) {
            contentValue = contentValue.replace(key, replacements.get(key));
        }
        
        // Remove the conditional endif tag if present
        contentValue = contentValue.replace('{{/if}}', '');
        
        return contentValue;
    }
    
    public static Messaging.SingleEmailMessage createEmail(Customer_Unit__c cu, String htmlBody, List<String> ccAddresses,String templateName ) {
        if(String.isBlank(cu.Account__r.Email_Address__c)) {
            return null;
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setHtmlBody(htmlBody);

        if(templateName=='Payment_Reminder_Soft')
            mail.setSubject('Payment Overdue - ' + cu.Name);
        else
            mail.setSubject('Formal Notice of Outstanding Down Payment/ Oqood registration fees/ Admin fees for Unit ' + cu.Name+ ', '+cu.Project__r.Name);
 

        mail.setToAddresses(new String[]{cu.Account__r.Email_Address__c});
        
        if(!ccAddresses.isEmpty()) {
          //  mail.setCcAddresses(ccAddresses);
         //   mail.setBccAddresses(ccAddresses);
        }

        if ( owea != null) {
            mail.setOrgWideEmailAddressId(owea.id);
        }else{
            return null;
        }
        
        mail.setSaveAsActivity(true);
        
        return mail;
    }
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new PaymentReminderSB_Batch());
    }
}