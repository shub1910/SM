public class SendGridAPIRequestWrapper {
    @InvocableVariable
    public String content;
    @InvocableVariable
    public String subject;
    @InvocableVariable
    public String toAddress;
    @InvocableVariable
    public Id targetObjectId;
    @InvocableVariable
    public List<String> ccAddress;
    @InvocableVariable
    public List<String> bccAddress;

    /*public SendGridAPIRequestWrapper(String content, String subject, String toAddress, Id targetObjectId) {
        this.content = content;
        this.subject = subject;
        this.toAddress = toAddress;
        this.targetObjectId = targetObjectId;
    }

    public SendGridAPIRequestWrapper() {

    }*/
}