@isTest
public class NOCControllerTest {
    
    @isTest
    static void testNOCControllerWithData() {
        // Create test Account (Seller and Buyer)
        Account seller = new Account(
            FirstName = 'John',
            LastName = 'Doe',
            Nationality__c = 'India',
            Passport_Number__c = 'ABC12345',
            PersonEmail = 'seller@example.com',
            PersonMobilePhone = '+971500000001',
            Arabic_First_Name__c = 'جون',
            Arabic_Last_Name__c = 'دو',
            Arabic_Nationality__c = 'بولندا'
        );
        insert seller;
        
        Account buyer = new Account(
            FirstName = 'Jane',
            LastName = 'Smith',
            Nationality__c = 'India',
            Passport_Number__c = 'XYZ67890',
            PersonEmail = 'buyer@example.com',
            PersonMobilePhone = '+971500000002',
            Arabic_First_Name__c = 'جين',
            Arabic_Last_Name__c = 'سميث',
            Arabic_Nationality__c = 'بلجيكا'
        );
        insert buyer;
        
        // Create Operating Unit (as a custom object or standard Account if reused)
        Operating_Units__c operatingUnit = new Operating_Units__c(Name = 'Unit 101');
        insert operatingUnit;
        
        // Create Project
        Project__c project = new Project__c(
            Name = 'SAMANA BABARI VIEWS',
            Address_1__c = 'Wadi Al Safa3',
            Plot_Number__c = 'Plot123',
            Seller_Name__c = 'John Doe',
            Seller_Email__c = 'seller@example.com',
            Operating_unit__c = operatingUnit.Id,
            Master_Developer__c = 'SAMANA',
            Master_Developer_Arabic__c = 'سمانا',
            Project_Name_Arabic__c = 'سمانا براري فيوز',
            Master_Developer_Address_Arabic__c = 'وادي الصفا 3'
        );
        insert project;

        // Create Sales Booking
        Sales_Booking__c oldSB = new Sales_Booking__c(Account__c = seller.Id, Project__c = project.Id);
        insert oldSB;

        Sales_Booking__c newSB = new Sales_Booking__c(Account__c = buyer.Id, Project__c = project.Id);
        insert newSB;
        List<Customer_Unit__c> cuList = new List<Customer_Unit__c> {
        new Customer_Unit__c (Name = 'Test', Sales_Booking__c  = newSB.Id),
        new Customer_Unit__c (Name = 'Test', Sales_Booking__c  = oldSB.Id)
        };
        Insert cuList;
        Recordtype rec = [SELECT Id FROM Recordtype WHERE DeveloperName = 'Assignment' AND sObjectType = 'Case' LIMIT 1];
        // Create Case
        Case caseRecord = new Case(
            Sales_Booking__c = oldSB.Id,
            New_Sales_Booking__c = newSB.Id,
            New_Customer_Unit__c = cuList[0].Id,
            Existing_Customer_Unit__c = cuList[1].Id,
            Status = 'Closed',
            RecordtypeID = rec.Id
        );
        insert caseRecord;
        
        // Set the URL parameter to simulate Page context
        Test.startTest();
        PageReference pageRef = Page.NocDocument; // Replace with actual VF page name
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', caseRecord.Id);

        // Instantiate the controller
        NOCController controller = new NOCController();
        Test.stopTest();
    }
    
    @isTest
    static void testNOCControllerWithNoCaseId() {
        // Simulate missing ID param
        Test.startTest();
        PageReference pageRef = Page.NocDocument;
        Test.setCurrentPage(pageRef);

        NOCController controller = new NOCController();
        Test.stopTest();
    }
}