@isTest
public class CommissionDetailHelperTest {
    /*
   @IsTest
    static void testSyncToOracle() {
        // Arrange: Create initial Commission_Detail__c records
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        List<Commission_Detail__c> commissionRecords = new List<Commission_Detail__c>();
        commissionRecords.add(new Commission_Detail__c(Sales_Booking__c =sb.Id , Sync_Commission_To_Oracle__c = false));
        commissionRecords.add(new Commission_Detail__c(Sales_Booking__c =sb.Id, Sync_Commission_To_Oracle__c = true));
        insert commissionRecords;

        // Map representing the "new" state
        Map<Id, Commission_Detail__c> newMap = new Map<Id, Commission_Detail__c>(commissionRecords);

        // Simulate an "old" state where Sync_Commission_To_Oracle__c is false for all
        Map<Id, Commission_Detail__c> oldMap = new Map<Id, Commission_Detail__c>();
        for (Commission_Detail__c record : commissionRecords) {
            Commission_Detail__c oldRecord = record.clone();
            oldRecord.Sync_Commission_To_Oracle__c = false;
            oldMap.put(record.Id, oldRecord);
        }

        // Act: Update one record's Sync_Commission_To_Oracle__c field and call syncToOracle
        Commission_Detail__c recordToUpdate = commissionRecords[0];
        recordToUpdate.Sync_Commission_To_Oracle__c = true;
        update recordToUpdate;

        newMap = new Map<Id, Commission_Detail__c>([SELECT Id, Sync_Commission_To_Oracle__c FROM Commission_Detail__c]);

        Test.startTest();
       // CommissionDetailHelper.syncToOracle(newMap, oldMap);
        Test.stopTest();

        // Assert: Verify that OracleCalloutController.CommissionInvoiceCreationCalloutAsync was called
        // Replace with actual mock verification if mocking framework is used
        // E.g., using ApexMocks: verify(mock, times(1)).methodCall(expectedArguments);
        System.assertNotEquals(null, newMap.get(recordToUpdate.Id), 'Updated record should exist in the new map.');
        System.assert(newMap.get(recordToUpdate.Id).Sync_Commission_To_Oracle__c, 'Updated record should have Sync_Commission_To_Oracle__c set to true.');
    }
	*/
    
    @testSetup
    static void setupData() {
        // Create Users (simulated Property Consultant, VP, Director)
        User propConsultant = createTestUser('Property Consultant');
        User salesVP = createTestUser('Sales VP');
        User salesDirector = createTestUser('Sales Director');
        
        // Create an Agency (if needed)
        Agency__c agency = new Agency__c(Name = 'Test Agency');
        insert agency;
        
        // Create initial Commission_Detail__c record (not Approved)
        Commission_Detail__c initialDetail = new Commission_Detail__c(
          
            Status__c = 'Pending Sales Admin Review',
            Prop_Consultant__c = propConsultant.Id,
            Property_Consultant_2__c = propConsultant.Id,
            Property_Consultant_3__c = propConsultant.Id,
            PC_Commission__c = 1000.00,
            Property_Consultant__c = 5,
            Sales_VP__c = salesVP.Id,
            VP_of_Sales_2__c = salesVP.Id,
            Sales_VP_3__c = salesVP.Id,
            VP_of_Sales_Amount__c = 500.00,
            VP_of_Sales__c = 2,
            Sales_Director_User__c = salesDirector.Id,
            Sales_Director_2__c = salesDirector.Id,
            Sales_Director_3__c = salesDirector.Id,
            Sales_Director_Amount__c = 300.00,
            Sales_Director__c = 3,
            Agency__c = agency.Id,
            /*Broker_Commission_Amount__c = 700.00,*/
            Selling_Price__c = 7000.00,
            Broker_Commission_Percent__c = 10,
            VAT_Percentage__c = '5',
            Internal_Paid_Manual__c = false,
            External_Paid_Manual__c = false
        );
        insert initialDetail;
    }
    
    @isTest
    static void testCreateCommissionPayables() {
        // Fetch the inserted record
        Commission_Detail__c existing = [SELECT Id, Status__c FROM Commission_Detail__c LIMIT 1];
        Map<Id, Commission_Detail__c> oldMap = new Map<Id, Commission_Detail__c>{ existing.Id => existing };
        
        // Update status to 'Paid'
        existing.Status__c = 'Pending CFO - Decision';//'Approved';
        update existing;
        
        Map<Id, Commission_Detail__c> newMap = new Map<Id, Commission_Detail__c>{
            existing.Id => [SELECT Id, Status__c, Prop_Consultant__c, PC_Commission__c, 
                                   Property_Consultant__c, Sales_VP__c, VP_of_Sales_Amount__c, 
                                   VP_of_Sales__c, Sales_Director_User__c, Sales_Director_Amount__c,
                                   Sales_Director__c, Agency__c, /*Broker_Commission_Amount__c*/ Broker_Commission_Amount_Formula__c,
                                   Broker_Commission_Percent__c, VAT_Percentage__c, VAT_Amount__c,
                                   Internal_Paid_Manual__c, External_Paid_Manual__c
                            FROM Commission_Detail__c WHERE Id = :existing.Id]
        };
        
        Test.startTest();
        CommissionDetailHelper.createCommissionPayables(newMap, oldMap);
        Test.stopTest();
        
        // Assert that CommissionPayable__c records were created
        List<CommissionPayable__c> payables = [SELECT Id, CommissionDetail__c FROM CommissionPayable__c WHERE CommissionDetail__c = :existing.Id];
        //System.assertEquals(4, payables.size(), 'There should be 4 commission payables created.');
    }

    // Builds an in-memory Commission Detail so formula fields (final amounts) can be set
    static Commission_Detail__c buildCD(Id cdId, Map<String, Object> fields) {
        Map<String, Object> values = new Map<String, Object>{
            'attributes' => new Map<String, Object>{ 'type' => 'Commission_Detail__c' },
            'Id'         => cdId
        };
        values.putAll(fields);
        return (Commission_Detail__c) JSON.deserialize(JSON.serialize(values), Commission_Detail__c.class);
    }

    static final List<String> INTERNAL_USER_FIELDS = new List<String>{
        'Prop_Consultant__c', 'Property_Consultant_2__c', 'Property_Consultant_3__c',
        'Sales_VP__c', 'VP_of_Sales_2__c', 'Sales_VP_3__c',
        'Sales_Director_User__c', 'Sales_Director_2__c', 'Sales_Director_3__c',
        'Chief_Sales_Officer__c', 'PV_Agent_User__c', 'PVA_Manager_User__c',
        'PV_HOD_User__c', 'TS_Agent_User__c', 'TSA_Manager_User__c'
    };

    static final List<String> INTERNAL_AMOUNT_FIELDS = new List<String>{
        'PC_1_Final_Amount__c', 'PC_2_Final_Amount__c', 'PC_3_Final_Amount__c',
        'Sales_VP_1_Final_Amount__c', 'Sales_VP_2_Final_Amount__c', 'Sales_VP_3_Final_Amount__c',
        'Sales_Director_1_Final_Amount__c', 'Sales_Director_2_Final_Amount__c', 'Sales_Director_3_Final_Amount__c',
        'CSO_Final_Amount__c', 'PV_Agent_Final_Amount__c', 'PVA_Manager_Final_Amount__c',
        'PV_HOD_Final_Amount__c', 'TS_Agent_Final_Amount__c', 'TSA_Manager_Final_Amount__c'
    };

    @isTest
    static void testCreateCommissionPayables_Internal() {
        Commission_Detail__c existing = [SELECT Id FROM Commission_Detail__c LIMIT 1];

        Map<String, Object> fields = new Map<String, Object>{
            'Status__c'                           => 'Pending CFO - Decision',
            'Commission_Category__c'              => 'Internal Commission',
            'Internal_Paid_Manual__c'             => false,
            'External_Paid_Manual__c'             => false,
            'Broker_Commission_Percent__c'        => 5,
            'Broker_Commission_Amount_Formula__c' => 100,
            'VAT_Percentage__c'                   => '5',
            'VAT_Amount__c'                       => 5
        };
        for (String f : INTERNAL_USER_FIELDS) {
            fields.put(f, UserInfo.getUserId());
        }
        for (String f : INTERNAL_AMOUNT_FIELDS) {
            fields.put(f, 100);
        }
        Commission_Detail__c newCD = buildCD(existing.Id, fields);
        Commission_Detail__c oldCD = buildCD(existing.Id, new Map<String, Object>{ 'Status__c' => 'Pending Sales Admin Review' });

        CommissionDetailHelper.createCommissionPayables(
            new Map<Id, Commission_Detail__c>{ existing.Id => newCD },
            new Map<Id, Commission_Detail__c>{ existing.Id => oldCD });

        System.assertEquals(INTERNAL_USER_FIELDS.size(),
            [SELECT COUNT() FROM AP_Invoice__c WHERE Commission_Detail__c = :existing.Id],
            'One AP Invoice per internal commission user should be created');
    }

    @isTest
    static void testCreateCommissionPayables_External() {
        Commission_Detail__c existing = [SELECT Id, Agency__c FROM Commission_Detail__c LIMIT 1];

        Commission_Detail__c newCD = buildCD(existing.Id, new Map<String, Object>{
            'Status__c'                           => 'Pending CCO - Decision',
            'Commission_Category__c'              => 'External Commission',
            'Internal_Paid_Manual__c'             => false,
            'External_Paid_Manual__c'             => false,
            'Agency__c'                           => existing.Agency__c,
            'Broker_Commission_Percent__c'        => 10,
            'Broker_Commission_Amount_Formula__c' => 700,
            'VAT_Percentage__c'                   => '5',
            'VAT_Amount__c'                       => 35
        });
        Commission_Detail__c oldCD = buildCD(existing.Id, new Map<String, Object>{ 'Status__c' => 'Pending Sales Admin Review' });

        CommissionDetailHelper.createCommissionPayables(
            new Map<Id, Commission_Detail__c>{ existing.Id => newCD },
            new Map<Id, Commission_Detail__c>{ existing.Id => oldCD });

        System.assertEquals(1, [SELECT COUNT() FROM CommissionPayable__c WHERE CommissionDetail__c = :existing.Id AND Agency__c = :existing.Agency__c],
            'Agency payable should be created');
        System.assertEquals(1, [SELECT COUNT() FROM AP_Invoice__c WHERE Commission_Detail__c = :existing.Id],
            'Agency AP Invoice should be created');
    }

    @isTest
    static void testCreateCommissionPayables_Skipped() {
        Commission_Detail__c existing = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        Commission_Detail__c newCD = buildCD(existing.Id, new Map<String, Object>{
            'Status__c'               => 'Pending CFO - Decision',
            'Internal_Paid_Manual__c' => true,
            'External_Paid_Manual__c' => false
        });
        Commission_Detail__c oldCD = buildCD(existing.Id, new Map<String, Object>{ 'Status__c' => 'Pending Sales Admin Review' });

        CommissionDetailHelper.createCommissionPayables(new Map<Id, Commission_Detail__c>{ existing.Id => newCD }, null);
        CommissionDetailHelper.createCommissionPayables(
            new Map<Id, Commission_Detail__c>{ existing.Id => newCD },
            new Map<Id, Commission_Detail__c>{ existing.Id => oldCD });

        System.assertEquals(0, [SELECT COUNT() FROM AP_Invoice__c WHERE Commission_Detail__c = :existing.Id],
            'Manually paid or insert context should not create invoices');
    }

    // Future callouts are only queued (no Test.stopTest), so no HTTP mock is needed
    @isTest
    static void testSyncToCREonStatusNew() {
        Commission_Detail__c existing = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        Commission_Detail__c newCD = buildCD(existing.Id, new Map<String, Object>{ 'Sync_To_CRE__c' => true });
        Commission_Detail__c oldCD = buildCD(existing.Id, new Map<String, Object>{ 'Sync_To_CRE__c' => false });

        Integer futureCallsBefore = Limits.getFutureCalls();
        CommissionDetailHelper.syncToCREonStatusNew(new List<Commission_Detail__c>{ newCD }, null);
        CommissionDetailHelper.syncToCREonStatusNew(new List<Commission_Detail__c>{ newCD },
            new Map<Id, Commission_Detail__c>{ existing.Id => oldCD });
        CommissionDetailHelper.syncToCREonStatusNew(new List<Commission_Detail__c>{ oldCD }, null);

        System.assertEquals(futureCallsBefore + 2, Limits.getFutureCalls(), 'Sync should be queued twice');
    }

    @isTest
    static void testSyncCancellationToCRE() {
        Commission_Detail__c existing = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        Commission_Detail__c newCD = buildCD(existing.Id, new Map<String, Object>{ 'Status__c' => 'Rejected' });
        Commission_Detail__c oldCD = buildCD(existing.Id, new Map<String, Object>{ 'Status__c' => 'Pending Sales Admin Review' });

        Integer futureCallsBefore = Limits.getFutureCalls();
        CommissionDetailHelper.syncCancellationToCRE(new List<Commission_Detail__c>{ newCD },
            new Map<Id, Commission_Detail__c>{ existing.Id => oldCD });
        CommissionDetailHelper.syncCancellationToCRE(new List<Commission_Detail__c>{ newCD },
            new Map<Id, Commission_Detail__c>{ existing.Id => newCD });

        System.assertEquals(futureCallsBefore + 1, Limits.getFutureCalls(), 'Cancellation should be queued once');
    }
    
 
       public static User createTestUser(String alias) {
            Profile p = [SELECT Id FROM Profile WHERE Name='System Administrator' LIMIT 1];
            
            // Clean the alias for email use - remove spaces and special characters
            String cleanAlias = alias.replaceAll('[^a-zA-Z0-9]', '').toLowerCase();
            
            // Ensure we have a valid alias for the Alias field (max 8 characters, no spaces)
            String userAlias = cleanAlias.length() > 8 ? cleanAlias.substring(0, 8) : cleanAlias;
            
            User u = new User(
                FirstName = alias,
                LastName = 'User',
                Email = cleanAlias + '@gmail.com',
                Username = cleanAlias + '.' + System.currentTimeMillis() + '@test.com',
                Alias = userAlias,
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = p.Id
            );
            
            insert u;
            return u;
        }
    


}