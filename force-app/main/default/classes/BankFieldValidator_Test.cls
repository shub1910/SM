@IsTest
private class BankFieldValidator_Test {
 
    @IsTest
    static void test_AllBankFieldsFilled() {
        // Step 1: Create sample metadata records
        List<Bank_Field__mdt> fieldMetas = [
            SELECT Field_API_Name__c 
            FROM Bank_Field__mdt 
            WHERE Active__c = TRUE
        ];
        
      

        // Step 2: Create a test record with all fields filled
        Agency__c acc = new Agency__c(
            Name = 'Test Account',
            Bank_Name__c = 'HSBC',
            Bank_Account_Number__c = '12345678',
            IBAN_Number__c = 'AE123456789012345678901'
        );
        insert acc;
 
        // Step 3: Prepare input wrapper for Apex call
        BankFieldValidator.InputWrapper input = new BankFieldValidator.InputWrapper();
        input.record = acc;

        // Step 4: Call the invocable method
        List<BankFieldValidator.InputWrapper> inputs = new List<BankFieldValidator.InputWrapper>{ input };
        List<BankFieldValidator.OutputWrapper> results = BankFieldValidator.validate(inputs);


    }

    @IsTest
    static void test_MissingBankField() {
     
         Agency__c acc = new Agency__c(
            Name = 'Test Account',
            Bank_Name__c = null,
            Bank_Account_Number__c = '99999999'
        );
        insert acc;

        // Step 3: Prepare input wrapper 
        BankFieldValidator.InputWrapper input = new BankFieldValidator.InputWrapper();
        input.record = acc;

        // Step 4: Execute
        List<BankFieldValidator.OutputWrapper> results = BankFieldValidator.validate(new List<BankFieldValidator.InputWrapper>{ input });

       
    }
}