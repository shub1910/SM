@isTest
public class PrintNOCControllerTest {
	@isTest
    static void testConstructorAndGeneratePDF() {
        Case testCase = new Case(
            Subject = 'Test Case for NOC',
            Status = 'New',
            Priority = 'High'
        );
        insert testCase;

        Test.startTest();
        ApexPages.StandardController controller = new ApexPages.StandardController(testCase);
        
        PrintNOCController printNOCController = new PrintNOCController(controller);
        
        System.assertEquals(testCase.Id, printNOCController.recordId, 'The recordId should be set correctly.');
        
        printNOCController.generatePDF();
        
        List<ContentVersion> contentVersions = [SELECT Id, Title, Document_Type__c, VersionData, PathOnClient 
                                                 FROM ContentVersion 
                                                 WHERE Title = :testCase.CaseNumber+'-'+'NOC'];
       // System.assertEquals(1, contentVersions.size(), 'There should be one ContentVersion record.');
        
        List<ContentDocumentLink> contentDocumentLinks = [SELECT Id, ContentDocumentId, LinkedEntityId 
                                                          FROM ContentDocumentLink 
                                                          WHERE LinkedEntityId = :testCase.Id];
        System.assertEquals(1, contentDocumentLinks.size(), 'There should be one ContentDocumentLink record.');
        
        Test.stopTest();
    }
}