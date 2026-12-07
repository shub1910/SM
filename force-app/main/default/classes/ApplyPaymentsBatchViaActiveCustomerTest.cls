@IsTest
public with sharing class ApplyPaymentsBatchViaActiveCustomerTest {
    
    @IsTest
    static void setupTestData() {
        // Account
        Account account = new Account(
            Name = 'Test Account'
           
        );
        insert account;
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-5);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+5);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;

        // Project
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        // Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Account__c = account.Id,
            Project__c = project.Id
        );
        insert salesBooking;

        // Customer Unit
        Customer_Unit__c customerunit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Status__c = 'Yes'
        );
        insert customerunit;
        
        // Credit Memos
        List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>{
            new Credit_Memo__c(
                Customer_Unit__c = customerunit.Id,
                Credit_Memo_Type__c = 'Customer Refund',
                Credit_Amount_Number__c = 999999999,
                Applied_Amount_Number__c = 0,
                Credit_Memo_Date__c = System.today(),
                Exchange_Rate__c = 2,
                RecordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Applicable' AND SObjectType='Credit_Memo__c' LIMIT 1].Id
            ),
            new Credit_Memo__c(
                Customer_Unit__c = customerunit.Id,
                Credit_Memo_Type__c = 'Fund Transfer',
                Credit_Amount_Number__c = 999999999,
                Applied_Amount_Number__c = 0,
                Exchange_Rate__c = 2,
                Credit_Memo_Date__c = System.today(),
                RecordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Applicable' AND SObjectType='Credit_Memo__c' LIMIT 1].Id
            ),
            new Credit_Memo__c(
                Customer_Unit__c = customerunit.Id,
                Credit_Memo_Type__c = 'Service Charges',
                Credit_Amount_Number__c = 999999999,
                Applied_Amount_Number__c = 0,
                Exchange_Rate__c = 2,
                Credit_Memo_Date__c = System.today(),
                RecordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Applicable' AND SObjectType='Credit_Memo__c' LIMIT 1].Id
            )
        };
        insert creditMemos;

        // Transaction Types
        Transaction_Type__c adminTrx = new Transaction_Type__c(
            Oracle_Transaction_Type_Name__c = 'Admin fee Invoice'
        );
        Transaction_Type__c oqoodTrx = new Transaction_Type__c(
            Oracle_Transaction_Type_Name__c = 'Oqood Invoice'
        );
        Transaction_Type__c dpTrxw = new Transaction_Type__c(
            Oracle_Transaction_Type_Name__c = 'DP'
        );
        insert new List<Transaction_Type__c>{adminTrx, oqoodTrx, dpTrxw};

        // Invoices covering all branches
        List<Invoice__c> invoices = new List<Invoice__c>{
            new Invoice__c(
                Customer_Unit__c = customerunit.Id,
                Invoice_Description__c = 'Admin Fee Invoice',
                Invoice_Category__c = 'Actual',
                Validated__c = true,
                OIC_Paas_Id__c = '888',
                Transaction_Type__c = adminTrx.Id
            ),
            new Invoice__c(
                Customer_Unit__c = customerunit.Id,
                Invoice_Description__c = 'Oqood Registration',
                Validated__c = true,
                OIC_Paas_Id__c = '888',
                Invoice_Category__c = 'Actual',
                Transaction_Type__c = oqoodTrx.Id
            ),
            new Invoice__c(
                Customer_Unit__c = customerunit.Id,
                Invoice_Description__c = 'DP',
                Validated__c = true,
                OIC_Paas_Id__c = '888',
                Transaction_Type__c = dpTrxw.Id,
                Invoice_Category__c = 'Actual'
            ),
            new Invoice__c(
                Customer_Unit__c = customerunit.Id,
                Invoice_Description__c = 'Other Charge',
                Validated__c = true,
                OIC_Paas_Id__c = '888',
                Transaction_Type__c = dpTrxw.Id,
                Invoice_Category__c = 'Actual'
            ),
            new Invoice__c(
                Customer_Unit__c = customerunit.Id,
                Invoice_Description__c = 'Down',
                Validated__c = true,
                OIC_Paas_Id__c = '888',
                Transaction_Type__c = dpTrxw.Id,
                Invoice_Category__c = 'Actual'
            )
        };
        insert invoices;

        // Invoice Items
        List<Invoice_Item__c> invoiceItems = new List<Invoice_Item__c>();
        for (Invoice__c inv : invoices) {
            invoiceItems.add(new Invoice_Item__c(
                Invoice__c = inv.Id,
                Due_Amount_Number__c = 10,
                Paid_Amount__c = 5,
                VAT__c = 5
            ));
        }
        insert invoiceItems;

        // Debit Memos
        List<Debit_Memo__c> debitMemos = new List<Debit_Memo__c>{
            new Debit_Memo__c(
                Customer_Unit__c = customerunit.Id,
                Debit_Memo_Type__c = 'Penalty On Late Payment',
                Debit_Amount_Number__c = 100,
                Applied_Amount_Number__c = 0,
                Debit_Memo_Date__c = System.today(),
                Debit_Memo_Category__c = 'Actual'
            ),
            new Debit_Memo__c(
                Customer_Unit__c = customerunit.Id,
                Debit_Memo_Type__c = 'Customer Refund',
                Debit_Amount_Number__c = 50,
                Applied_Amount_Number__c = 0,
                Debit_Memo_Date__c = System.today(),
                Debit_Memo_Category__c = 'Actual'
            ),
            new Debit_Memo__c(
                Customer_Unit__c = customerunit.Id,
                Debit_Memo_Type__c = 'Fund Transfer',
                Debit_Amount_Number__c = 75,
                Applied_Amount_Number__c = 0,
                Debit_Memo_Date__c = System.today(),
                Debit_Memo_Category__c = 'Actual'
            ),
            new Debit_Memo__c(
                Customer_Unit__c = customerunit.Id,
                Debit_Memo_Type__c = 'Service Charges on Unit for Owners Association',
                Debit_Amount_Number__c = 120,
                Applied_Amount_Number__c = 0,
                Debit_Memo_Date__c = System.today(),
                Debit_Memo_Category__c = 'Actual'
            )
        };
        insert debitMemos;

        // Receipts (optional, currently commented out)
        List<Receipt__c> receipts = new List<Receipt__c>{
            new Receipt__c(
                Customer_Unit__c = customerunit.Id,
                Oracle_Receipt_Status__c = 'CLEARED,'
            ),
            new Receipt__c(
                Customer_Unit__c = customerunit.Id,
                Oracle_Receipt_Status__c = 'CLEARED',
                Cheque_Type__c = 'PDC'
            )
        };
        // insert receipts;

        List<Id> unitIds = new List<Id>();
         unitIds.add(customerunit.Id);

        Database.executeBatch(new ApplyPaymentsBatchViaActiveCustomerUnits(unitIds));
    }
}