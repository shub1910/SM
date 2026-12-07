public class Crm_SendReminderEmailLwcController {

    @AuraEnabled
    public static String sendEmailToAccount(String cuId){
        try{
            System.debug('check cuId '+cuId);
            Customer_Unit__c cu = [Select Id, Account__c, Account__r.Name, Account__r.Email_Address__c, Name
                                   from Customer_Unit__c where Id =:cuId limit 1];
           
            if((cu.Account__c == null) || (cu.Account__r.Email_Address__c == '' || cu.Account__r.Email_Address__c == null)){
                return 'noEmailFound';
            }
            
            List<CRM_Mandatory_Document__mdt> lstDocs = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c,
                                                         Is_Required__c, Buyer_Type__c, Label, Language
                                                         FROM CRM_Mandatory_Document__mdt];
            
        //    EmailTemplate template = [SELECT Id, Subject, HtmlValue, Body
        //                              FROM EmailTemplate WHERE DeveloperName = 'Document_Reminder_Email' LIMIT 1];
            
       //     String emailBody = template.Body;
            
       //     System.debug('>>> '+cu.Account__r.Name +'>>>> '+emailBody);
        //   	emailBody = emailBody.replace('{accountName}', cu.Account__r.Name);
        //    emailBody = emailBody.replace('{customerUnit}', cu.Name);
            
            
         //   String table = generateTableHTML(lstDocs);     
            
           // emailBody = emailBody.replace('{table}', table);
            
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new List<String>{cu.Account__r.Email_Address__c});
     //       mail.setSubject(template.Subject);
       //     mail.setPlainTextBody(emailBody);
            //mail.setHtmlBody(emailBody);
            
            //Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail }); //Disabled_Email_Activity - 01/08/2025
            
            return 'success';
            
        }catch(Exception e){
            System.debug('Exception Raised '+e.getLineNumber() +' >>  '+e.getMessage());
            return 'error';
        }
    }
    /*
     public static String generateTableHTML(List<CRM_Mandatory_Document__mdt> lstDocs) {
        String tableHTML = '<div> <br></br>';
        tableHTML += '<table border="0" >';
        tableHTML += '<tr>';
        tableHTML += '<th>Documents </th>';
//        tableHTML += '<th>Buyer Type</th>';
       // tableHTML += '<th>Document Name</th>';
        tableHTML += '</tr>';

        for (CRM_Mandatory_Document__mdt doc : lstDocs) {
            
            String docNameWithBuyerType = doc.Document_Type__c;
            if (doc.Buyer_Type__c != null && doc.Buyer_Type__c != '') {
                docNameWithBuyerType += ' (' + doc.Buyer_Type__c + ')';
            }
            
            tableHTML += '<tr>';
            tableHTML += '<td> &#8226; ' + (docNameWithBuyerType != null ? docNameWithBuyerType : '') + '</td>';
           // tableHTML += '<td>' + (doc.Buyer_Type__c != null ? doc.Buyer_Type__c : '') + '</td>';
        //    tableHTML += '<td>' + (doc.MasterLabel != null ? doc.MasterLabel : '') + '</td>';
            tableHTML += '</tr>';
        }

        tableHTML += '</table>';
        tableHTML += '</div> <br></br>';
        return tableHTML;
    }*/
}