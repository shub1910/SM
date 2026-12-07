@isTest
public class CrmCreatePopSrControllerTest {
    @isTest
    static void testGetInitValues(){
        Account account = TestDataFactoryClass.getAccount();
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c unit = new Customer_Unit__c(Account__c = account.Id, Name = 'Unit 1', Sales_Booking__c = sb.id);
        insert unit;
        
        CRM_Mandatory_Document__mdt doc = [SELECT Id, Document_Type__c, Support_Process__c, Mode_of_payment__c FROM CRM_Mandatory_Document__mdt WHERE Is_Required__c = true LIMIT 1];
        
        Test.startTest();
        CrmCreatePopSrController.InitValue initValue = CrmCreatePopSrController.getInitValues(account.Id);
        Test.stopTest();
        System.assertNotEquals(null, initValue);
        System.assert(initValue.units.size() > 0, 'Expected units to be populated');
        System.assert(initValue.docList.size() > 0, 'Expected docList to be populated');
        System.assert(initValue.modeOfPayment.size() > 0, 'Expected modeOfPayment to be populated');
    }
    @isTest
    static void testCaseInsertion(){
        Account account = TestDataFactoryClass.getAccount();
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c unit = new Customer_Unit__c(Account__c = account.Id, Name = 'Unit 1', Sales_Booking__c = sb.id);
        insert unit;
        
        Map<String, Boolean> checkboxMap = new Map<String, Boolean>{ 'Is_Customer_POA__c' => true };
            Map<String, Object> result = CrmCreatePopSrController.caseInsertion(
                account.Id,
                'Cheque',
                'Personal',
                123456,
                'Cash',
                'USD',
                'Open',
                new List<String>(),
                1000.00,
                3.65,
                checkboxMap,
                true,null,'test Remark', null,
                null, null, null, null, null, null, false, null, false, null, false, false, sb.Id, null, null,true,'[{}]'
            );     
        System.assert(result.containsKey('payload'), 'Expected case ID in payload');
        
        List<Receipt__c> receipts = new List<Receipt__c>();
        for (Integer i = 0; i < 2; i++) {
            receipts.add(new Receipt__c(
                Cheque_Type__c = 'PDC',
                Cheque__c = 'Cheque' + i,
                Cheque_Date__c = Date.today().addDays(10),
                Receipt_Amount_Number__c = 1000 + i,
                Sync_Receipt_to_Oracle__c = true,
                Unidentified__c = true
            ));
        }
        insert receipts;
        
        Map<String, Object> result1 = CrmCreatePopSrController.fetchReceipts('Cheque1', '', 'test');
    }
    
    @isTest
    static void testPopBankDetailsInsertion(){
        Case caseRecord = new Case(Subject = 'Test Case', RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('POP').getRecordTypeId());
        insert caseRecord;
        
        String bankDetailsStr = '[{"reference": "Ref001", "amount": 500.00, "dateofpayment": "2023-01-01", "bankname": "Test Bank"}]';
        
        Map<String, Object> result = CrmCreatePopSrController.popBankDetailsInsertion(bankDetailsStr, caseRecord.Id);
        
        System.assertEquals('success', result.get('status'));
        System.assert(result.containsKey('payload'), 'Expected payload to be populated');
    }
    
    @isTest
    static void testCustomerUnitsInsertions(){
        Case caseRecord = new Case(Subject = 'Test Case', RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('POP').getRecordTypeId());
        insert caseRecord;
        
        Account account = TestDataFactoryClass.getAccount();
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c unit = new Customer_Unit__c(Account__c = account.Id, Name = 'Unit 1', Sales_Booking__c = sb.id);
        insert unit;
        
        String unitDetailsStr = '[{"amount": 500.00, "unit": "' + unit.Id + '"}]';
        
        Map<String, Object> result = CrmCreatePopSrController.customerUnitsInsertions(unitDetailsStr, caseRecord.Id);
        
        System.assertEquals('success', result.get('status'));
        System.assert(result.containsKey('payload'), 'Expected payload to be populated');
    }
    
    @isTest
    static void test_getCustomerUnit() {
        
        Account account = TestDataFactoryClass.getAccount();
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c unit = new Customer_Unit__c(Account__c = account.Id, Name = 'Unit 1', Sales_Booking__c = sb.id);
        insert unit;
        
        Test.startTest();
        Customer_Unit__c result = CrmCreatePopSrController.getCustomerUnit(sb.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.Block_Financial_Transactions__c, 'Field must match');
    }
    
    @isTest
    static void testCaseInsertionCrypto() {
        Account account = TestDataFactoryClass.getAccount();
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c unit = new Customer_Unit__c(Account__c = account.Id, Name = 'Unit 1', Sales_Booking__c = sb.id);
        insert unit;
        
        Test.startTest();
        CrmCreatePopSrController.getComplianceWarnings();
        Map<String, Boolean> checkboxMap = new Map<String, Boolean>{ 'Is_Customer_POA__c' => true };
            Map<String, Object> result = CrmCreatePopSrController.caseInsertion(
                account.Id,
                'Crypto',
                'Personal',
                123456,
                'Cash',
                'USD',
                'Open',
                new List<String>(),
                1000.00,
                3.65,
                checkboxMap,
                true,null,'test Remark', null,
                null, null, null, null, null, null, false, null, true, null, false, false, sb.Id, null, null,false,'{}'
            );     
        System.assert(result.containsKey('payload'), 'Expected case ID in payload');
        Test.stopTest();
        
    }
}