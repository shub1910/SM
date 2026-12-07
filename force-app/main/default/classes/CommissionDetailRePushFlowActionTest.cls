@IsTest
private class CommissionDetailRePushFlowActionTest {
    private static Commission_Detail__c buildCommissionDetail(Boolean internal) {
        Commission_Detail__c cd = new Commission_Detail__c(Type__c = 'Direct Sales');

        if (Schema.SObjectType.Commission_Detail__c.fields.Commission_Category__c.isCreateable()) {
            cd.Commission_Category__c = internal ? 'Internal Commission' : 'External Commission';
        } else if (internal) {
            Map<String, Schema.RecordTypeInfo> recordTypes =
                Schema.SObjectType.Commission_Detail__c.getRecordTypeInfosByDeveloperName();
            if (recordTypes.containsKey('Internal_Commission')) {
                cd.RecordTypeId = recordTypes.get('Internal_Commission').getRecordTypeId();
            }
        }
        return cd;
    }

    private static CommissionDetailRePushFlowAction.Request buildRequest(Id recordId) {
        CommissionDetailRePushFlowAction.Request req = new CommissionDetailRePushFlowAction.Request();
        req.recordId = recordId;
        return req;
    }

    private static String errorMessageOf(Id commissionDetailId) {
        return [SELECT Request_Error_Message__c FROM Commission_Detail__c WHERE Id = :commissionDetailId]
            .Request_Error_Message__c;
    }

    private static void assertRePushError(List<CommissionDetailRePushFlowAction.Request> requests, String expectedMessage) {
        Boolean exceptionThrown = false;
        try {
            CommissionDetailRePushFlowAction.repushToCRE(requests);
        } catch (CommissionDetailRePushFlowAction.RePushFlowException ex) {
            exceptionThrown = true;
            System.assertEquals(expectedMessage, ex.getMessage());
        }
        System.assertEquals(true, exceptionThrown, 'Expected RePushFlowException: ' + expectedMessage);
    }

    // ---------------------------------------------------------------
    // Id validation
    // ---------------------------------------------------------------

    @IsTest
    static void testNullRequests_throws() {
        assertRePushError(null, 'Commission Detail Id is required.');
    }

    @IsTest
    static void testEmptyRequests_throws() {
        assertRePushError(
            new List<CommissionDetailRePushFlowAction.Request>(),
            'Commission Detail Id is required.'
        );
    }

    @IsTest
    static void testNullRequestElement_throws() {
        assertRePushError(
            new List<CommissionDetailRePushFlowAction.Request>{ null },
            'Commission Detail Id is required.'
        );
    }

    @IsTest
    static void testNullRecordId_throws() {
        assertRePushError(
            new List<CommissionDetailRePushFlowAction.Request>{ buildRequest(null) },
            'Commission Detail Id is required.'
        );
    }

    // ---------------------------------------------------------------
    // Object type validation
    // ---------------------------------------------------------------

    @IsTest
    static void testWrongObjectType_throws() {
        Account acc = new Account(Name = 'Not A Commission Detail');
        insert acc;

        assertRePushError(
            new List<CommissionDetailRePushFlowAction.Request>{ buildRequest(acc.Id) },
            'Re Push must be started from a Commission Detail.'
        );
    }

    @IsTest
    static void testWrongObjectTypeAmongValidRecords_throws() {
        Commission_Detail__c cd = buildCommissionDetail(true);
        insert cd;
        Account acc = new Account(Name = 'Not A Commission Detail');
        insert acc;

        assertRePushError(
            new List<CommissionDetailRePushFlowAction.Request>{
                buildRequest(cd.Id),
                buildRequest(acc.Id)
            },
            'Re Push must be started from a Commission Detail.'
        );
    }

    // ---------------------------------------------------------------
    // Category validation
    // ---------------------------------------------------------------

    @IsTest
    static void testNonInternalCommission_throws() {
        Commission_Detail__c external = buildCommissionDetail(false);
        insert external;

        assertRePushError(
            new List<CommissionDetailRePushFlowAction.Request>{ buildRequest(external.Id) },
            'Re Push is allowed only for Internal Commission.'
        );
    }

    @IsTest
    static void testMixedInternalAndExternal_throwsAndNothingIsPushed() {
        Commission_Detail__c internalCd = buildCommissionDetail(true);
        Commission_Detail__c externalCd = buildCommissionDetail(false);
        insert new List<Commission_Detail__c>{ internalCd, externalCd };

        Test.startTest();
        assertRePushError(
            new List<CommissionDetailRePushFlowAction.Request>{
                buildRequest(internalCd.Id),
                buildRequest(externalCd.Id)
            },
            'Re Push is allowed only for Internal Commission.'
        );
        Test.stopTest();

        System.assertEquals(null, errorMessageOf(internalCd.Id),
            'Nothing should be pushed when any record is not an Internal Commission.');
    }

    // ---------------------------------------------------------------
    // Successful push (the @future method runs at Test.stopTest)
    // ---------------------------------------------------------------

    @IsTest
    static void testInternalCommission_pushIsTriggered() {
        Commission_Detail__c internalCd = buildCommissionDetail(true);
        insert internalCd;

        Test.startTest();
        CommissionDetailRePushFlowAction.repushToCRE(
            new List<CommissionDetailRePushFlowAction.Request>{ buildRequest(internalCd.Id) }
        );
        Test.stopTest();

        System.assertEquals('Customer Unit is required.', errorMessageOf(internalCd.Id),
            'The outbound push should have processed the record.');
    }

    @IsTest
    static void testMultipleInternalCommissions_allPushed() {
        Commission_Detail__c cd1 = buildCommissionDetail(true);
        Commission_Detail__c cd2 = buildCommissionDetail(true);
        insert new List<Commission_Detail__c>{ cd1, cd2 };

        Test.startTest();
        CommissionDetailRePushFlowAction.repushToCRE(
            new List<CommissionDetailRePushFlowAction.Request>{
                buildRequest(cd1.Id),
                buildRequest(cd2.Id)
            }
        );
        Test.stopTest();

        System.assertEquals('Customer Unit is required.', errorMessageOf(cd1.Id));
        System.assertEquals('Customer Unit is required.', errorMessageOf(cd2.Id));
    }

    @IsTest
    static void testDuplicateRecordIds_pushedOnce() {
        Commission_Detail__c cd = buildCommissionDetail(true);
        insert cd;

        Test.startTest();
        CommissionDetailRePushFlowAction.repushToCRE(
            new List<CommissionDetailRePushFlowAction.Request>{
                buildRequest(cd.Id),
                buildRequest(cd.Id)
            }
        );
        Test.stopTest();

        System.assertEquals('Customer Unit is required.', errorMessageOf(cd.Id));
    }
}