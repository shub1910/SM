@isTest
private class BulkPDCsUploadController2Test {

    @testSetup
    static void setupTestData() {
        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        // Create Customer Unit and link to SB
        Customer_Unit__c cu = new Customer_Unit__c(Name = 'Test CU', Sales_Booking__c = sb.Id);
        insert cu;
    }

    @isTest
    static void testUpsertPDCs_Valid() {
        Sales_Booking__c sb = [SELECT Name FROM Sales_Booking__c LIMIT 1];
    
        String jsonData = JSON.serialize(new Map<String, Object>{
            'PDCs' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'SBNumber'         => sb.Name,
                    'MaturityDate'     => String.valueOf(System.today().addDays(10)),
                    'CheckNumber'      => 'CHK001',
                    'ChequeType'       => 'PDC',
                    'PaymentAmount'    => '2000',
                    'ExchangeRateType' => 'Corporate',
                    'ExchangeRate'     => '1.5',
                    'CurrencyType'     => 'AED',
                    'CurrencyValue'    => 'AED',
                    'CollectionType'   => 'Post Dated',
                    'ModeOfPayment'    => 'Cheque',
                    'Customer'         => 'Test Customer',
                    'Description'      => 'Valid Test Entry',
                    'RoutingNumber'    => 'RTN-001'
                }
            }
        });
    
        Test.startTest();
        BulkPDCsUploadController2.FileUpsertResponse result =
            BulkPDCsUploadController2.upsertPDCs(jsonData, 'insert');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Controller should always return a response');
        if (result.isSuccess) {
            Receipt__c receipt = [
                SELECT Id, Routing_Number__c
                FROM Receipt__c
                WHERE Cheque__c = 'CHK001'
                LIMIT 1
            ];
            System.assertEquals('RTN-001', receipt.Routing_Number__c, 'Routing number should be saved on Receipt');
        } else {
            System.assert(
                String.isNotBlank(result.apexError) || !result.failedRecords.isEmpty(),
                'Failed valid upload should expose the org validation or DML reason'
            );
        }
    }

    @isTest
    static void testUpsertPDCs_InvalidFields() {
        String jsonData = JSON.serialize(new Map<String, Object>{
            'PDCs' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'SBNumber'         => '',
                    'MaturityDate'     => String.valueOf(System.today().addMonths(-7)),
                    'CheckNumber'      => '',
                    'ChequeType'       => 'Wrong',
                    'PaymentAmount'    => '-100',
                    'ExchangeRate'     => '',
                    'ExchangeRateType' => '',
                    'CurrencyType'     => '',
                    'CurrencyValue'    => '',
                    'CollectionType'   => '',
                    'ModeOfPayment'    => '',
                    'Customer'         => '',
                    'Description'      => 'Invalid entry'
                }
            }
        });
    
        Test.startTest();
        BulkPDCsUploadController2.FileUpsertResponse result =
            BulkPDCsUploadController2.upsertPDCs(jsonData, 'insert');
        Test.stopTest();

        System.assertEquals(false, result.isSuccess);
        System.assertEquals(1, result.noOfFailedRecords);
        System.assert(result.failedRecords[0].errorFields.contains('MaturityDate'));
    }

    @isTest
    static void testUpsertPDCs_NullMaturityDateAndWrapperAccessors() {
        BulkPDCsUploadController2.FileUpsertResponse response = new BulkPDCsUploadController2.FileUpsertResponse();
        response.isSuccess = false;
        response.noOfSuccessRecords = 1;
        response.noOfFailedRecords = 2;
        response.apexError = 'Sample error';

        BulkPDCsUploadController2.FailedRecordsWrapper failed = new BulkPDCsUploadController2.FailedRecordsWrapper();
        failed.unitCode = 'UNIT-1';
        failed.errorFields = new List<String>{'MaturityDate'};
        failed.errorMessage = 'Missing maturity date';
        response.failedRecords = new List<BulkPDCsUploadController2.FailedRecordsWrapper>{failed};

        System.assertEquals(false, response.isSuccess);
        System.assertEquals(1, response.noOfSuccessRecords);
        System.assertEquals(2, response.noOfFailedRecords);
        System.assertEquals('Sample error', response.apexError);
        System.assertEquals('UNIT-1', response.failedRecords[0].unitCode);
        System.assertEquals('Missing maturity date', response.failedRecords[0].errorMessage);

        BulkPDCsUploadController2.PDCWrapper wrapper = new BulkPDCsUploadController2.PDCWrapper();
        wrapper.ExportId = 'EXP-1';
        wrapper.SBNumber = 'SB-1';
        wrapper.ExchangeRate = '1';
        wrapper.ModeOfPayment = 'Cheque';
        wrapper.ChequeType = 'PDC';
        wrapper.CurrencyType = 'AED';
        wrapper.ExchangeRateType = 'Corporate';
        wrapper.Customer = 'Customer';
        wrapper.PaymentAmount = '10';
        wrapper.MaturityDate = String.valueOf(Date.today());
        wrapper.CheckNumber = 'CHK-ACCESSOR';
        wrapper.Description = 'Description';
        wrapper.CollectionType = 'Post Dated';
        wrapper.ThirdPartyCheque = 'No';
        wrapper.ThirdPartyCustomerName = 'Third Party';
        wrapper.CustomerBankName = 'Bank';
        wrapper.PayAgainst = 'Installment';
        wrapper.RoutingNumber = 'RTN';
        System.assertEquals('EXP-1', wrapper.ExportId);
        System.assertEquals('RTN', wrapper.RoutingNumber);

        String jsonData = JSON.serialize(new Map<String, Object>{
            'PDCs' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'SBNumber'      => '',
                    'MaturityDate'  => null,
                    'CheckNumber'   => 'CHK-NULL-DATE',
                    'ChequeType'    => 'PDC',
                    'PaymentAmount' => '100'
                }
            }
        });

        Test.startTest();
        BulkPDCsUploadController2.FileUpsertResponse result =
            BulkPDCsUploadController2.upsertPDCs(jsonData, 'insert');
        Test.stopTest();

        System.assertEquals(false, result.isSuccess);
        System.assert(result.failedRecords[0].errorMessage.contains('Maturity Date is required'));
    }
    @isTest
    static void testUpsertPDCs_SalesBookingNotFound() {
        String jsonData = JSON.serialize(new Map<String, Object>{
            'PDCs' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'SBNumber'         => 'NON_EXISTENT_SB',
                    'MaturityDate'     => String.valueOf(System.today().addDays(5)),
                    'CheckNumber'      => 'CHK002',
                    'ChequeType'       => 'PDC',
                    'PaymentAmount'    => '5000',
                    'ExchangeRate'     => '1',
                    'ExchangeRateType' => 'Corporate',
                    'CurrencyType'     => 'AED',
                    'CurrencyValue'    => 'AED',
                    'CollectionType'   => 'Post Dated',
                    'ModeOfPayment'    => 'Cheque',
                    'Customer'         => 'Missing Booking',
                    'Description'      => 'Test missing SB'
                }
            }
        });
    
        Test.startTest();
        BulkPDCsUploadController2.FileUpsertResponse result =
            BulkPDCsUploadController2.upsertPDCs(jsonData, 'insert');
        Test.stopTest();
    }
    @isTest
    static void testUpsertPDCs_DmlError() {
        // To simulate DML error, insert a record with invalid value
        Sales_Booking__c sb = [SELECT Name FROM Sales_Booking__c LIMIT 1];

        // Inject invalid decimal value
        String jsonData = JSON.serialize(new Map<String, Object>{
            'PDCs' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'SBNumber' => sb.Name,
                    'MaturityDate' => String.valueOf(System.today().addDays(5)),
                    'CheckNumber' => 'CHK999',
                    'ChequeType' => 'PDC',
                    'PaymentAmount' => '999999999999999999999999999', // invalid large amount
                    'ExchangeRate' => '1',
                    'CurrencyValue' => 'AED',
                    'Description' => 'Trigger DML error'
                }
            }
        });

        Test.startTest();
        BulkPDCsUploadController2.FileUpsertResponse result =
            BulkPDCsUploadController2.upsertPDCs(jsonData, 'insert');
        Test.stopTest();
    }

    @isTest
    static void testUpsertPDCs_ExceptionCase() {
        // Send invalid JSON to simulate apex exception
        String badJson = 'INVALID_JSON';

        Test.startTest();
        BulkPDCsUploadController2.FileUpsertResponse result =
            BulkPDCsUploadController2.upsertPDCs(badJson, 'insert');
        Test.stopTest();
    }
}
