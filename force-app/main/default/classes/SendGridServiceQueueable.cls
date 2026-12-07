public with sharing class SendGridServiceQueueable implements Queueable,Database.AllowsCallouts{
    SendGridAPIRequestWrapper reqWrapper = new SendGridAPIRequestWrapper();
    public SendGridServiceQueueable(String content, String subject, String toAddress, Id targetObjectId,List<String> ccAddress) {
        try{
            this.reqWrapper.content = content;
            this.reqWrapper.subject = subject;
            this.reqWrapper.toAddress = toAddress;
            this.reqWrapper.targetObjectId = targetObjectId;
            this.reqWrapper.ccAddress = ccAddress;
        } catch(Exception e){
            System.debug('e.lineNumber ::::: '+ e.getLineNumber() + ' ::::: '+ e.getMessage());
        }
    }

    public void execute(QueueableContext context) {
        system.debug('Inside Queueable');
        String fromAddress = System.Label.From_Address;
        String fromName = System.Label.From_Name;
        //CreateSendGridEmailService.createSendGridRequest(reqWrapper.content,reqWrapper.subject,reqWrapper.toAddress,reqWrapper.targetObjectId,null);
          CreateSendGridEmailService.createSendGridRequestFromAddress(reqWrapper.content,reqWrapper.subject,reqWrapper.toAddress,reqWrapper.targetObjectId,System.Label.From_Address,System.Label.From_Name,null,reqWrapper.ccAddress,null); 
    }
}