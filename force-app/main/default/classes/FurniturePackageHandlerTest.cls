@IsTest
private class FurniturePackageHandlerTest {

    public static List<Furniture_Package__c> createTestData (String projectName, Integer defaultCount, Integer nonDefaultCount) {

        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Active_Property__c = true,
            Project_Currency__c = 'AED',
            Anticipated_Handover_Date__c = Date.today().addMonths(6),
            Anticipated_Completion_Date__c = Date.today().addMonths(12)
        );
        insert testProject;

        List<Furniture_Package__c> packages = new List<Furniture_Package__c>();

        for (Integer i = 0; i < defaultCount; i++) {
            packages.add(new Furniture_Package__c(
                Name = 'Default FP ' + i,
                Project__c = testProject.Id,
                Default__c = 'Yes'
            ));
        }

        for (Integer i = 0; i < nonDefaultCount; i++) {
            packages.add(new Furniture_Package__c(
                Name = 'Non-Default FP ' + i,
                Project__c = testProject.Id,
                Default__c = 'No'
            ));
        }
        insert packages;
        return packages;
    }

    @IsTest
    static void testSingleDefaultAllowed() {
        List<Furniture_Package__c> existingPackages = createTestData('Project A', 0, 2);
        Furniture_Package__c newFP = new Furniture_Package__c(
            Name = 'New Default FP',
            Project__c = existingPackages[0].Project__c,
            Default__c = 'Yes'
        );
        List<Furniture_Package__c> newRecords = new List<Furniture_Package__c>{ newFP };

        Test.startTest();
        insert newRecords;
        //FurniturePackageHandler.handleDefaultDP(newRecords);
        Test.stopTest();
    }

    @IsTest
    static void testSecondDefaultBlocked() {
        List<Furniture_Package__c> existingPackages = createTestData('Project B', 1, 1);
        Id projectId = existingPackages[0].Project__c;
        Furniture_Package__c newFP = new Furniture_Package__c (Name = 'Conflicting Default FP', Project__c = projectId, Default__c = 'Yes');
        List<Furniture_Package__c> newRecords = new List<Furniture_Package__c> { newFP };
        Test.startTest();
        insert newRecords;
        //FurniturePackageHandler.handleDefaultDP(newRecords);
        Test.stopTest();
    }


    @IsTest
    static void testUpdateToDefaultBlocked() {
        
        Project__c proj = new Project__c(Name = 'Project C');
        insert proj;

        Furniture_Package__c existingDefault = new Furniture_Package__c(Project__c = proj.Id, Default__c = 'Yes');
        Furniture_Package__c targetToUpdate = new Furniture_Package__c(Project__c = proj.Id, Default__c = 'No');
        insert new List<Furniture_Package__c> { existingDefault, targetToUpdate };

        targetToUpdate.Default__c = 'Yes';
        List<Furniture_Package__c> newRecords = new List<Furniture_Package__c>{ targetToUpdate };

        Test.startTest();
        upsert newRecords;
        //FurniturePackageHandler.handleDefaultDP(newRecords);
        Test.stopTest();
    }
}