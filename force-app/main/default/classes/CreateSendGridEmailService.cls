/* Test Class - SendGridServiceQueueableTest*/
public class CreateSendGridEmailService {
 
    public static EmailMessage createSendGridRequest(String content, String subject, String toAddress, Id targetObjectId , List<Attachment> attachmentList) {
       // String bookingOwnerEmailAdd = [SELECT Id from Customer_Unit__c where id =:targetObjectId];
        
        String fromAddress = System.Label.From_Address;
        String fromName = System.Label.From_Name;
        String ccAddress;
        EmailMessage mail = new EmailMessage();
        String contentValue= content;
        string toAddressReq = '';
        string ccAddressReq = '';
        String ccAddressReqForBookingOwner = '';
        String ccAddressForBookingOwner = '';
        if(targetObjectId.getSObjectType().getDescribe().getName() == 'Customer_Unit__c'){
            ccAddressForBookingOwner = [SELECT id,Sales_Booking__r.Owner.Email from Customer_Unit__c where id=: targetObjectId].Sales_Booking__r.Owner.Email;
        }
        system.debug('toAddress ==> ' + toAddress);
        if(targetObjectId.getSObjectType().getDescribe().getName() != 'Receipt__c' && targetObjectId.getSObjectType().getDescribe().getName() != 'Sales_Booking__c'){
            ccAddress = 'crm@samana-group.com';
        }
        if(toAddress.contains(',')){
            system.debug('Inside Contains');
             Set<String> toAddressessReq = new Set<String>();
            for(String toAdd : toAddress.Split(',')){
                if(toAddressReq !=''){
                    toAddressReq += ', '+'{ "email" : "' + toAdd + '"}';
                }else{
                    toAddressReq = '{ "email" : "' + toAdd + '"}';
                }
                if(toAddressReq.endsWith(',')){
                   toAddressReq=toAddressReq.removeEnd(', '); 
                }
                system.debug('toAddressReq');
            }
        }else{
           toAddressReq = '{ "email" : "' + toAddress + '"}'; 
        }
        
        if(ccAddress != null){
            ccAddressReq = '{ "email" : "' + ccAddress + '"}';
        }
        
        ccAddressReqForBookingOwner = (ccAddressForBookingOwner != '' && ccAddressForBookingOwner != toAddress) ? '{ "email" : "' + ccAddressForBookingOwner + '"}' : null;
        //toAddressReq = '{ "email" : " + toAddress + "}';
        mail.ToAddress = toAddress;
        String request  = '{'
            + '"personalizations": [ { '
            + '    "to" : [' + toAddressReq +  '], ';
            if(String.isNotBlank(ccAddressReq) && String.isNotBlank(ccAddressReqForBookingOwner)){
                request+= '    "cc" : [' + ccAddressReq +  ', ' + ccAddressReqForBookingOwner+ '], ';
            }
            else if(String.isBlank(ccAddressReq) && String.isNotBlank(ccAddressReqForBookingOwner)){
                request+= '    "cc" : [' + ccAddressReqForBookingOwner +  '], ';
            }else if(String.isNotBlank(ccAddressReq) && String.isBlank(ccAddressReqForBookingOwner)){
                request+= '    "cc" : [' + ccAddressReq +  '], ';
            }
           System.debug('request:::'+request);
            //+ '    "to" : [ + toAddressReq +  ], '
            request+= '    "subject" : "' + subject + '"';
        
        request += ' } ], ' +
            ' "from" : { "email" : "' + fromAddress + '", "name" : "' + fromName + '" },' +
            ' "tracking_settings" :  { ' +
            '   "open_tracking" :  { "enable": true , "substitution_tag" : "" } , ' +
            '   "ganalytics" : { "enable": true , "utm_source" : "" , "utm_medium" : "" , "utm_term" : "" , "utm_content" : "" , "utm_campaign" : "" } ' +
            ' } ';
        
        request += ', "content" : [ { "type": "text/html", "value": ' + json.serialize(contentValue) + '} ] ';
        /*
			Added by 		: Rahul Salunke
			modified date 	: 8-7-24
			Desc 			: to make this method generic adding attachments to mail
		*/
        String mailbody;
        if(attachmentList != null && attachmentList.size() > 0) {
            System.debug('Enter Attachment');
            request += ', "attachments" : [';
            
            for (Attachment objAttach : attachmentList) {
                if(objAttach.ParentId == targetObjectId) {
                    if( objAttach.Body != null ) {  
                        mailbody = EncodingUtil.base64Encode(objAttach.Body);
                        if (String.isNotBlank(mailbody)) { 
                            request += '{ "content" : "' + mailbody + '" , "filename" : "' + objAttach.Name + '" }  ';
                        }
                    }
                }
            }
            request += ']';
        }
        
        request += ' } ';
        System.debug('req: '+request);
        system.debug(LoggingLevel.Finest, request);
        HttpRequest req = new HttpRequest();
        req.setEndpoint(Label.SendGridURL);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + Label.SendGridKey);
        req.setBody(request);
        
        Http http = new Http();
        HttpResponse response = new HttpResponse();
        response = http.send(req);
        System.debug('response status code' + response.getStatus());
        if (response != null && response.getStatus() == 'Accepted') {
            mail.FromAddress = fromAddress;
            mail.FromName = fromName;
            mail.TextBody = content;
            mail.HtmlBody = content;
            mail.subject = Subject;
            mail.MessageDate = System.today();
            mail.RelatedToId = targetObjectId;
            System.debug('mail' + mail);
            return mail;
        }
        return null;
    }

    @InvocableMethod(label='Send emails using SendGrid' description='Send emails using SendGrid Email Service')
    public static void sendEmailUsingSendGridEmailService(List<SendGridAPIRequestWrapper> calloutRequestWrapperList) {
        String toAddressList = '';
        for(SendGridAPIRequestWrapper reqWrapper : calloutRequestWrapperList){
            system.debug('Inside reqWrapper');
              Id jobId = System.enqueueJob(new SendGridServiceQueueable(reqWrapper.content, reqWrapper.subject, reqWrapper.toAddress, reqWrapper.targetObjectId,reqWrapper.ccAddress));
            System.debug('Text messages job Id => ' + jobId);
            //createSendGridRequest(reqWrapper.content, reqWrapper.subject, reqWrapper.toAddress, reqWrapper.targetObjectId , null);
            /*if(toAddressList == ''){
                toAddressList = reqWrapper.toAddress;
            } else {
                toAddressList = toAddressList + ',' + reqWrapper.toAddress;
            }*/
            System.debug('toAddressList ::::: '+ reqWrapper.toAddress);
        }
        //System.debug('toAddressList ::::: '+  calloutRequestWrapperList[0].toAddress);
        //createSendGridRequest(reqWrapper.content, reqWrapper.subject, reqWrapper.toAddress, reqWrapper.targetObjectId);
        //createSendGridRequest(calloutRequestWrapperList[0].content, calloutRequestWrapperList[0].subject, calloutRequestWrapperList[0].toAddress, calloutRequestWrapperList[0].targetObjectId);
    }

    public static EmailMessage createSendGridRequestFromAddress(String content, String subject, String toAddress, Id targetObjectId ,String fromAddress, String fromName, List<Attachment> attachmentList, List<String> ccAddressList, List<String> bccAddress) {
        EmailMessage mail = new EmailMessage();
        String contentValue= content;
        string toAddressReq = '';
        string ccAddressReq = '';
        String bccAddressString = '';
        String bccAddressReq;
        String ccAddress;

        if(toAddress.contains(',')){
            system.debug('Inside Contains');
             Set<String> toAddressessReq = new Set<String>();
            for(String toAdd : toAddress.Split(',')){
                if(toAddressReq !=''){
                    toAddressReq += ', '+'{ "email" : "' + toAdd + '"}';
                }else{
                    toAddressReq = '{ "email" : "' + toAdd + '"}';
                }
                if(toAddressReq.endsWith(',')){
                   toAddressReq=toAddressReq.removeEnd(', '); 
                }
                system.debug('toAddressReq');
            }
        }else{
           toAddressReq = '{ "email" : "' + toAddress + '"}'; 
        }

        if(bccAddress != null){
            for(String bccAdd : bccAddress){
                bccAddressString = bccAddressString + '{ "email" : "' + bccAdd + '"},';
            }
            if(String.isNotBlank(bccAddressString)) {
                bccAddressReq = bccAddressString.removeEnd(',');
            }
        }
        
        if(ccAddressList != null){
            for(String ccAdd : ccAddressList){
                ccAddressReq = ccAddressReq + '{ "email" : "' + ccAdd + '"},';
            }
            if(String.isNotBlank(ccAddressReq)) {
                ccAddress = ccAddressReq.removeEnd(',');
            }
            
        }
        
        
        String request  = '{'
            + '"personalizations": [ { '
            + '    "to" : [' + toAddressReq +  '], ';
            if(String.isNotBlank(ccAddress)){
                request+= '    "cc" : [' + ccAddress + '], ';
            }
            if(String.isNotBlank(bccAddressReq)){
                request+= '    "bcc" : [' + bccAddressReq + '], ';
            }
            
            //+ '    "to" : [ + toAddressReq +  ], '
            request+= '    "subject" : "' + subject + '"';
        
        request += ' } ], ' +
            ' "from" : { "email" : "' + fromAddress + '", "name" : "' + fromName + '" },' +
            ' "tracking_settings" :  { ' +
            '   "open_tracking" :  { "enable": true , "substitution_tag" : "" } , ' +
            '   "ganalytics" : { "enable": true , "utm_source" : "" , "utm_medium" : "" , "utm_term" : "" , "utm_content" : "" , "utm_campaign" : "" } ' +
            ' } ';
        
        request += ', "content" : [ { "type": "text/html", "value": ' + json.serialize(contentValue) + '} ] ';
        /*
			Added by 		: Rahul Salunke
			modified date 	: 8-7-24
			Desc 			: to make this method generic adding attachments to mail
		*/
        String mailbody;
        if(attachmentList != null && attachmentList.size() > 0) {
            System.debug('Enter Attachment');
            request += ', "attachments" : [';
            
            for (Attachment objAttach : attachmentList) {
                if(objAttach.ParentId == targetObjectId) {
                    if( objAttach.Body != null ) {  
                        mailbody = EncodingUtil.base64Encode(objAttach.Body);
                        if (String.isNotBlank(mailbody)) { 
                            request += '{ "content" : "' + mailbody + '" , "filename" : "' + objAttach.Name + '" }  ';
                        }
                    }
                }
            }
            request += ']';
        }
        
        request += ' } ';
        System.debug('req: '+request);
        system.debug(LoggingLevel.Finest, request);
        HttpRequest req = new HttpRequest();
        req.setEndpoint(Label.SendGridURL);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + Label.SendGridKey);
        req.setBody(request);
        
        Http http = new Http();
        HttpResponse response = new HttpResponse();
        response = http.send(req);
        system.debug('response '+response.getBody());
        System.debug('response status code' + response.getStatus());
        if (response != null && response.getStatus() == 'Accepted') {
            mail.ToAddress = toAddress;
            mail.FromAddress = fromAddress;
            mail.FromName = fromName;
            mail.TextBody = content;
            mail.HtmlBody = content;
            mail.subject = Subject;
            mail.MessageDate = System.today();
            mail.Status = '3';
            mail.RelatedToId = targetObjectId;
            mail.Response_Status__c = 'Accepted';
            System.debug('mail' + mail);
            
        }else{
            mail.ToAddress = toAddress;
            mail.FromAddress = fromAddress;
            mail.FromName = fromName;
            mail.TextBody = content;
            mail.HtmlBody = content;
            mail.subject = Subject;
            mail.MessageDate = System.today();
            mail.RelatedToId = targetObjectId;
            mail.Response_Status__c = 'Failure';
            Exception__c exc1 = Logger.createSObjectLog('ERROR', null,'Send Grid email sending failed',  response.getBody(), targetObjectId,'createSendGridRequest', 'createSendGridRequestFromAddress', true) ;
            //Exception__c exc1 = Logger.createInvoiceLog('ERROR',null,response.getBody(),'Send Grid email sending failed',targetObjectId ,'createSendGridRequest','createSendGridRequestFromAddress',true);
        }
        return mail;

    }
}