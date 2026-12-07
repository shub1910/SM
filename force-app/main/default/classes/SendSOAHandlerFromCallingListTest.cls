@isTest 
public with sharing class SendSOAHandlerFromCallingListTest {
    
    @TestSetup 
    static void makeData(){
        // Create test data
        Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@gmail.com'
        );
        insert testAccount;
        
        // Create Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'Saudi Arabia'
        );
        insert testProject;
        
        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;
        
        // Create Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Reminder1_Notice_Date__c = System.today()
        );
        insert testUnit;
        
        Buyer__c buyer = new Buyer__c(Platform_Source__c = 'Bangalore Event' , Medium__c = 'Walk-in', Sales_Booking__c = sb.Id, Status__c = 'Active', Account__c = testAccount.Id,
                                     Email__c = 'buyer1@gmail.com');
        insert buyer;
        // Create existing calling list
       Id collectionRecordTypeId;
       Map<String, Schema.RecordTypeInfo> recordTypeInfoMap = Schema.SObjectType.Calling_List__c.getRecordTypeInfosByName();
       if (recordTypeInfoMap.containsKey('Collection_List')) {
       collectionRecordTypeId = recordTypeInfoMap.get('Collection_List').getRecordTypeId();
       }
            
        
        Calling_List__c existingList = new Calling_List__c(
            Customer_Unit__c = testUnit.Id,
            Account__c = testAccount.Id,
            Collection_Bucket__c = '0-30',
           // RecordTypeId = collectionRecordTypeId,
            Days_Overdue__c = 15,
            Type__c = 'DP',
            Overdue_Amount__c = 500,
            Last_Invoice_Total__c = 500
        );
        insert existingList;
    }
    
   
    @isTest
    public static void testGenerateAndEmailPDF(){
       
        Calling_List__c caseRec = [SELECT Id FROM Calling_List__c LIMIT 1]; 
        Test.startTest();
        SendSOAHandlerFromCallingList.generateAndEmailPDF(caseRec.Id);
        Test.stopTest();
    }
    
   
    
    @isTest
    public static void testGenerateSOAWithCustomOWEA(){
        Calling_List__c caseRec = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandlerFromCallingList.generateAndEmailPDFWithOWEA(caseRec.Id, 'Test OWEA');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
   
    @isTest
    public static void testGetDefaultOrgWideEmailAddress(){
        Test.startTest();
        SendSOAHandlerFromCallingList.getDefaultOrgWideEmailAddress();
        Test.stopTest();
    }
    
  
    
  
    
    @isTest
    public static void testBlankOWEAName(){
        Calling_List__c caseRec = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandlerFromCallingList.generateAndEmailPDFWithOWEA(caseRec.Id, '');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
   
    
   
    
}