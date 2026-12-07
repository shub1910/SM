@istest
public class EmailDispatcherServiceTest {
    @TestSetup
    static void setupTestData() {
        Account testAccount = new Account(Name = 'Test Account',Email_Address__c = 'test@example.com' );
        insert testAccount;
        Contact con = new Contact(LastName = 'Test Contact',Email = 'test@example.com');
         insert con;
        // Create Project
        Project__c testProject = new Project__c( Name = 'Test Project' );
        insert testProject;        
        Sales_Booking__c sb = new Sales_Booking__c(Project__c = testProject.Id);
        insert sb;
        // Create Building
        Building__c testBuilding = new Building__c( Name = 'Test Building',Building_Code__c = 'TB-001',  Project__c = testProject.Id );
        insert testBuilding;
        Floor__c testFloor = new Floor__c( Building__c = testBuilding.Id,  Floor_Code__c = 'RD01');
        insert testFloor;
        // Create Inventory
        Inventory__c testInventory = new Inventory__c( Floor__c = testFloor.id, Building__c = testBuilding.Id);
        insert testInventory;
        // Create Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.id,
            Project__c = testProject.Id,
            Building__c = testBuilding.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Inventory__c = testInventory.Id,
            Reminder1_Notice_Date__c = System.today()
        );
        insert testUnit;
    }
    
    @isTest
    static void testSendEmailWithTemplateIdOrHTMLBody() {
        id ContactId =[SELECT id FROM Contact LIMIT 1].id;
        id AccountId =[SELECT id FROM Account LIMIT 1].id;
        id EmailTemplateId =[SELECT id FROM EMAILTEMPLATE WHERE ISActive =true LIMIT 1].id;
        EmailDispatcherService.EmailMessageWrapper msgWrap = new EmailDispatcherService.EmailMessageWrapper();
        List<string> toAddress = new List<string>();
        toAddress.add('karunakara.raja@dxfuturetech.com');
        List<string> ccAddress = new List<string>();
        ccAddress.add('karunakara.raja@dxfuturetech.com');
        List<string> bccAddress = new List<string>();
        bccAddress.add('karunakara.raja@dxfuturetech.com');
        msgWrap.emailFlagMasterName ='TESTEMAIL';
        msgWrap.toAddress.addAll(toAddress);
        msgWrap.ccAddress.addAll(ccAddress);
        msgWrap.bccAddress.addAll(bccAddress);
        msgWrap.emailSubject='';
        msgWrap.isPlainText=false;
        msgWrap.emailbody='';
        msgWrap.templateId=EmailTemplateId;
        msgWrap.targetObjectId =ContactId; //Lead//Contact user
        msgWrap.whatId =AccountId;
        msgWrap.senderDisplayName ='Collection Email';
        msgWrap.SaveAsActivity =false;
        List<EmailDispatcherService.EmailMessageWrapper> emailDataLst = new List<EmailDispatcherService.EmailMessageWrapper>();
        emailDataLst.add(msgWrap);
        Test.startTest();
        EmailDispatcherService.SendEmailCustom(emailDataLst);
        Test.stopTest();
    }
    @isTest
    static void testSendEmailAndMassEmail() {
        id ContactId =[SELECT id FROM Contact LIMIT 1].id;
        id AccountId =[SELECT id FROM Account LIMIT 1].id;
        id EmailTemplateId =[SELECT id FROM EMAILTEMPLATE WHERE ISActive =true LIMIT 1].id;
        List<EmailDispatcherService.EmailMessageWrapper> emailDataLst = new List<EmailDispatcherService.EmailMessageWrapper>();
        List<string> toAddress = new List<string>();
        toAddress.add('karunakara.raja@dxfuturetech.com');
        List<string> ccAddress = new List<string>();
        ccAddress.add('karunakara.raja@dxfuturetech.com');
        List<string> bccAddress = new List<string>();
        bccAddress.add('karunakara.raja@dxfuturetech.com');
        /////SINGLE EMAIL/////
        //With Template ID
        EmailDispatcherService.EmailMessageWrapper msgWrap = new EmailDispatcherService.EmailMessageWrapper();
        msgWrap.emailFlagMasterName ='TESTEMAIL';
        msgWrap.toAddress.addAll(toAddress);
        msgWrap.ccAddress.addAll(ccAddress);
        msgWrap.bccAddress.addAll(bccAddress);
        msgWrap.emailSubject='';
        msgWrap.isPlainText=false;
        msgWrap.emailbody='';
        msgWrap.templateId=EmailTemplateId;
        msgWrap.targetObjectId =ContactId; //Lead//Contact user
        msgWrap.whatId =AccountId;
        msgWrap.SaveAsActivity =false;
        msgWrap.senderDisplayName ='Collection Email';
        emailDataLst.add(msgWrap);
        //With Plain Text and Subject
        EmailDispatcherService.EmailMessageWrapper msgWrap2 = new EmailDispatcherService.EmailMessageWrapper();
        msgWrap2.emailFlagMasterName ='TESTEMAIL';
        msgWrap2.toAddress.addAll(toAddress);
        msgWrap2.ccAddress.addAll(ccAddress);
        msgWrap2.bccAddress.addAll(bccAddress);
        msgWrap2.emailSubject='This is Email Subject';
        msgWrap2.isPlainText=true;
        msgWrap2.emailbody='This is Email Body';
        msgWrap2.templateId=null;
        msgWrap2.targetObjectId =ContactId; //Lead//Contact user
        msgWrap2.whatId =AccountId;
        msgWrap2.SaveAsActivity =false;
        msgWrap.senderDisplayName ='Collection Email';
        
        // 1. Create the ContentVersion record
        ContentVersion cv = new ContentVersion();
        cv.Title = 'new File';
        cv.PathOnClient = 'new File.txt';
        cv.VersionData = Blob.valueOf('This is the content of my test file.');
        cv.FirstPublishLocationId = AccountId; 
        insert cv;
        
        emailDataLst.add(msgWrap2);
        //With HTML Text and Subject
        EmailDispatcherService.EmailMessageWrapper msgWrap3 = new EmailDispatcherService.EmailMessageWrapper();
        msgWrap3.emailFlagMasterName ='TESTEMAIL';
        msgWrap3.toAddress.addAll(toAddress);
        msgWrap3.ccAddress.addAll(ccAddress);
        msgWrap3.bccAddress.addAll(bccAddress);
        msgWrap3.emailSubject='This is Email Subject';
        msgWrap3.isPlainText=false;
        msgWrap3.emailbody='<b> This is Email Body <b/>';
        msgWrap3.templateId=null;
        msgWrap3.targetObjectId =[SELECT id FROM Contact LIMIT 1].id; //Lead//Contact user
        msgWrap3.whatId =[SELECT id FROM Account LIMIT 1].id;
        msgWrap3.SaveAsActivity =false;
        msgWrap3.senderDisplayName ='Collection Email';
        msgWrap3.contentVersionIdLst =new List<id>{cv.id};
        emailDataLst.add(msgWrap3);
        
        /////MASS EMAIL/////
        EmailDispatcherService.EmailMessageWrapper msgWrap4 = new EmailDispatcherService.EmailMessageWrapper();
        msgWrap4.emailFlagMasterName ='TESTEMAIL';
        msgWrap4.toAddress.addAll(toAddress);
        msgWrap4.ccAddress.addAll(ccAddress);
        msgWrap4.bccAddress.addAll(bccAddress);
        msgWrap4.emailSubject='This is Email Subject';
        msgWrap4.isMassEmail=true;
        msgWrap4.isPlainText=false;
        msgWrap4.emailbody='<b> This is Email Body <b/>';
        msgWrap4.templateId=[SELECT id FROM EMAILTEMPLATE WHERE ISActive =true LIMIT 1].id;
        msgWrap4.targetObjectId =[SELECT id FROM Contact LIMIT 1].id; //Lead//Contact user
        msgWrap4.SaveAsActivity =false;
        msgWrap4.senderDisplayName ='Collection Email';
        emailDataLst.add(msgWrap4);
        
        Test.startTest();
        EmailDispatcherService.SendEmailInChunks(emailDataLst);
        EmailDispatcherService.createExceptionForEmail(emailDataLst ,'Testing','Error in Sending Email',null);
        List<string> errorList = new List<string>();
        errorList.add('An Error Occured');
        EmailDispatcherService.createExceptionForEmail(null,'SendEmail.logResults', null,errorList);
        Database.executeBatch(new EmailDispatcherBatch(emailDataLst));
        Test.stopTest();
    }
    
    
    @isTest
    static void testSendEmailTogetException() {
        id ContactId =[SELECT id FROM Contact LIMIT 1].id;
        id AccountId =[SELECT id FROM Account LIMIT 1].id;
        id EmailTemplateId =[SELECT id FROM EMAILTEMPLATE WHERE ISActive =true LIMIT 1].id;
        EmailDispatcherService.EmailMessageWrapper msgWrap = new EmailDispatcherService.EmailMessageWrapper();
        List<string> toAddress = new List<string>();
        toAddress.add('karunakara.raja@dxfuturetech.com');
        List<string> ccAddress = new List<string>();
        ccAddress.add('karunakara.raja@dxfuturetech.com');
        List<string> bccAddress = new List<string>();
        bccAddress.add('karunakara.raja@dxfuturetech.com');
        msgWrap.emailFlagMasterName ='TESTEMAIL';
        msgWrap.toAddress.addAll(toAddress);
        msgWrap.ccAddress.addAll(ccAddress);
        msgWrap.bccAddress.addAll(bccAddress);
        msgWrap.emailSubject='';
        msgWrap.isPlainText=false;
        msgWrap.emailbody='';
        msgWrap.templateId=EmailTemplateId;
        msgWrap.targetObjectId =ContactId; //Lead//Contact user
        msgWrap.whatId =AccountId;
        msgWrap.senderDisplayName ='Invalid Email';
        msgWrap.SaveAsActivity =false;
        List<EmailDispatcherService.EmailMessageWrapper> emailDataLst = new List<EmailDispatcherService.EmailMessageWrapper>();
        emailDataLst.add(msgWrap);
        Test.startTest();
        EmailDispatcherService.SendEmailCustom(emailDataLst);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateEmailLogs_WithRelatedToId_AndAttachment() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
            Map<id,string> orgWideIdVsEmailAddressMap = new Map<id,string>();
            OrgWideEmailAddress OrgWideEmail = new OrgWideEmailAddress();
            for(OrgWideEmailAddress eachOrgWideEmail : [select Id,Address,DisplayName from OrgWideEmailAddress where  IsVerified = true LIMIT 1]){
                OrgWideEmail = eachOrgWideEmail;
                orgWideIdVsEmailAddressMap.put(eachOrgWideEmail.id, eachOrgWideEmail.Address);
            }
        // Prepare email
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setSubject('Account Subject');
        mail.setPlainTextBody('Account Body');
        // mail.setToAddresses(new String[] {'acc@example.com'});
        mail.setOrgWideEmailAddressId(OrgWideEmail.id);
        
        
        // Attachment
        Messaging.EmailFileAttachment efa = new Messaging.EmailFileAttachment();
        efa.setFileName('AccFile.txt');
        efa.setBody(Blob.valueOf('AccBody'));
        
        EmailDispatcherLoggerHelper.EmaiLogWrapper wrapper = EmailDispatcherLoggerHelper.generateEmailLogWrapper(
            acc.Id, mail,orgWideIdVsEmailAddressMap,null );
        
        Test.startTest();
        EmailDispatcherLoggerHelper.createEmailLogs(new List<EmailDispatcherLoggerHelper.EmaiLogWrapper>{wrapper});
        Test.stopTest();
    }
}