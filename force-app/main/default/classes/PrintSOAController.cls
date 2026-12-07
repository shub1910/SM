public class PrintSOAController {
    public string recordId {get; set;}
    public string pageURL {get; set;}
    public Boolean isFaulty { get; set; } //newly added
    
    public PrintSOAController(ApexPages.StandardController controller) {
        this.recordId = controller.getRecord().Id;
        //List<String> profiles = System.Label.Restrict_GenerateSOA_Profiles.split(',');
       // System.debug('profiles : '+profiles);
        //System.debug('this.recordId : '+this.recordId);
        //System.debug('this.pageURL : '+this.pageURL);
        //System.debug('this.controller.getRecord().Id : '+controller.getRecord().Id);
        if(!String.isBlank(this.recordId)) { //newly added
            Customer_Unit__c unit = [SELECT Id,Faulty_Unit__c FROM Customer_Unit__c WHERE Id = :recordId LIMIT 1];
            List<User> users = [SELECT Id, Profile.Name FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
            this.isFaulty = (unit.Faulty_Unit__c && users[0]?.Profile?.Name.contains('Collection')) ? true : false;
        } // till here
    }
    
    public void generatePDF() {
        // Create audit log first
        createvoidlog();
        
        System.debug('Here in generatepdf');
        System.debug('generatepdf :: this.recordId : '+this.recordId);
        List<Id> customerUnitIds = new List<Id>();
        customerUnitIds.add(this.recordId);
        if (isFaulty != true) { // newly added
            CustomerUnitHandler.createDocument(customerUnitIds);
        } // this as well
    }
    
    public Void createvoidlog() {
        Audit_log__c auditLog = new Audit_log__c();
        
        auditLog.Customer_Unit__c = this.recordId;
        auditLog.Generated_By__c = UserInfo.getUserId();
        auditLog.Generated_Date__c = System.now();

        
        insert auditLog;
    }
}