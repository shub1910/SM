public with sharing class QueryHelper {
    
    
        public static map<id,Invoice__c> getInvoiveRecords(List<ID> idLst){
            return new map<id,Invoice__c>([
                SELECT 
                Id, Name,CreatedDate,Name__c,Invoice_Type__c,Currency__c,Invoice_Description__c,Customer_Name__c,Billing_Date__c,Due_Amount_Inclusive_VAT__c,Due_Amount__c,Invoice_Due_Date__c,Amount_Paid__c,Adjusted_Amount__c,VAT_Amount__c,Transaction_Type__c,Transaction_Type__r.AR_Transaction_Type_Name__c, Transaction_Type_Id__c,Tax_Classification_Code__c,
                GL_Date__c,Is_Migrated__c,
                Sales_Booking__c,Sales_Booking__r.name,Sales_Booking__r.Agency__r.name,  Sales_Booking__r.Project__r.Project_Code__c,
                Customer_Unit__c,Customer_Unit__r.Name,Customer_Unit__r.Customer_Unit_Code__c,
                Customer_Unit__r.Project__r.Legal_Entity__c,Customer_Unit__r.Project__r.name,
                Customer_Unit__r.Account__r.Account_Number__c,Customer_Unit__r.Account__r.Name,  Customer_Unit__r.Project__r.Operating_Unit__c,Customer_Unit__r.Project__r.Operating_Unit__r.Name,Customer_Unit__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
                Payment_Term__c,Payment_Term__r.Name, Payment_Term__r.Payment_Date__c,Transaction_Type__r.Oracle_Transaction_Type_Name__c,
                Transaction_Type2__c,Transaction_Type2__r.AR_Transaction_Type_Name__c,(Select id, name,Immediate_Registration_fees__c,Due_Amount_Number__c,Paid_Amount__c,Currency__c,BalanceToPay__c,Adjust_Amount__c,Description__c,Item_Type__c,VAT__c,Transaction_Type__c,Transaction_Type__r.AR_Transaction_Type_Name__c from Invoice_Items__r)        
                FROM Invoice__c  
                WHERE id=:idLst
            ]);
        }
        
        public static List<Invoice_Item__c> getInvoiceItemRecords(List<ID> idLst){
            return new List<Invoice_Item__c>([
            Select id,Invoice__c,name,Immediate_Registration_fees__c,Due_Amount_Number__c,Paid_Amount__c,Currency__c,
            BalanceToPay__c,Adjust_Amount__c,Description__c,Item_Type__c,VAT__c,Transaction_Type__c,
            Transaction_Type__r.AR_Transaction_Type_Name__c
            from Invoice_Item__c
            WHERE Invoice__c =: idLst
            ]);
        }
        //Tax Classification Code?
        //what is booking contract?
    
        public static map<id,Receipt__c> getRecieptRecords(List<ID> idLst){
            return new map<id,Receipt__c>( [
                SELECT 
                Id, Name,CreatedBy.name,Oracle_Number__c,Receipt_Name__c,Receipt_Number__c,Customer_Name__c,Mode_of_Payment__c,Receipt_Date__c,Receipt_Amount_Number__c,Applied_Amount_Number__c,Unapplied_Amount__c,Receipt_Amount_Project_Currency__c,
                Receipt_Method_ID__c,Receipt_Method_Name__c, Receipt_Method__r.Name, Bank_Transfer_Date__c,GL_Date__c,Currency__c,Exchange_Rate__c,Exchange_Rate_Date__c,CreatedDate,Unidentified__c,Is_Converted_To_Identified__c,
                Is_Receipt_Reversed__c, Receipt_Reversal_Response_Message__c, Receipt_Reversal_Response_Status__c, Sync_Receipt_Reversal_to_Oracle__c, Reversal_GL_Date__c,
                Payment_ReferenceId__c,Exchange_Rate_Type__c,Customer_KYC_Due__c,Is_KYC_done_after_receipt__c,Description__c,
                Customer_Unit__c,Customer_Unit__r.Name,Customer_Unit__r.Customer_Unit_Code__c,
                Customer_Unit__r.Project__r.Legal_Entity__c,Customer_Unit__r.Project__r.name,Customer_Unit__r.Project__r.Project_Code__c,
                Customer_Unit__r.Account__r.Account_Number__c,Customer_Unit__r.Account__r.Name,  Customer_Unit__r.Project__r.Operating_Unit__c,Customer_Unit__r.Project__r.Operating_Unit__r.Name,Customer_Unit__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c, 
                EOI__c,EOI__r.name,Is_Migrated__c,
                Sales_Booking__r.Project__r.name, Sales_Booking__r.Project__r.Project_Code__c, 
                Sales_Booking__r.Project__r.Operating_Unit__c,Sales_Booking__r.Project__r.Operating_Unit__r.Name, Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
                Oracle_Receipt_Status__c, GL_Date_Unidentified__c,Cheque__c  // added by vikas

                FROM Receipt__c 
                WHERE id=:idLst
            ]);
        }    

        public static map<Id, PDC__c> getPDCRecords(List<ID> idLst){ //PDC__c
            return new map<Id, PDC__c>( [
                SELECT 
                Id, Name,CreatedBy.name, CreatedDate,Cheque__c, Cheque_Amount__c, Inventory_cheque_status__c, Cheque_Date__c, Converted_Date__c, Remarks__c, LastModifiedDate, LastModifiedBy.Name,  
                OIC_Paas_Id__c,     
                Receipt__r.id,Receipt__r.Oracle_Number__c, Receipt__r.Receipt_Name__c,Receipt__r.Receipt_Number__c,Receipt__r.Customer_Name__c,Receipt__r.Mode_of_Payment__c,Receipt__r.Receipt_Date__c,
                Receipt__r.Receipt_Amount_Number__c,Receipt__r.Applied_Amount_Number__c,Receipt__r.Unapplied_Amount__c,
                Receipt__r.Receipt_Method_ID__c,Receipt__r.Receipt_Method_Name__c, Receipt__r.Receipt_Method__r.Name, Receipt__r.GL_Date__c,Receipt__r.Currency__c,Receipt__r.Exchange_Rate__c,

                Customer_Unit__c, Customer_Unit__r.Name, Customer_Unit__r.Customer_Unit_Code__c,
                Customer_Unit__r.Project__r.Legal_Entity__c, Customer_Unit__r.Project__c, Customer_Unit__r.Project__r.name, Customer_Unit__r.Project__r.Project_Code__c,
                Customer_Unit__r.Account__r.Account_Number__c, Customer_Unit__r.Account__r.Name, Customer_Unit__r.Project__r.Operating_Unit__c, 
                Customer_Unit__r.Project__r.Operating_Unit__r.Name,  Customer_Unit__r.Project__r.Operating_Unit__r.Business_Unit_Id__c, Customer_Unit__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c, 
                
                Receipt__r.Sales_Booking__r.Project__r.name, Receipt__r.Sales_Booking__r.Project__r.Project_Code__c, 
                Receipt__r.Sales_Booking__r.Project__r.Operating_Unit__c, Receipt__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name, 
                Receipt__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c, Receipt__r.Sales_Booking__r.Project__r.Operating_Unit__r.Business_Unit_Id__c,
                (SELECT Field, OldValue, NewValue, CreatedDate, CreatedBy.Name FROM Histories where Field='Inventory_cheque_status__c' order by CreatedDate DESC )
                
                FROM PDC__c 
                WHERE Id=:idLst
            ]);
        }

        public static map<id,Receipt__c> getExchangeRateReceiptRecords(List<ID> idLst){
            return new map<id,Receipt__c>( [
                SELECT 
                Id, Name, Receipt_Name__c, Receipt_Number__c, Currency__c, Exchange_Rate__c, Exchange_Rate_Date__c
                FROM Receipt__c 
                WHERE id=:idLst
            ]);
        }
        
         //For Apply / UnApply Reciept
         public static map<id,Transaction__c> getTransactionRecords(List<ID> idLst){
            return new map<id,Transaction__c>([
                SELECT 
                Id, Name,CreatedBy.name,Sync_Transaction_to_Oracle__c,Amount_Number__c,Balance_Amount__c,CreatedDate,Invoie__c,
                Invoice_Item__c,Invoice_Item__r.Invoice__r.Name__c,Invoice_Item__r.Invoice__r.Is_Migrated__c, Invoice_Item__r.Invoice__r.Transaction_Type__c,Invoice_Item__r.Invoice__r.Transaction_Type__r.AR_Transaction_Type_Name__c,
                Invoice_Item__r.Invoice__r.Name, Debit_Memo__c, Debit_Memo__r.Name, Debit_Memo__r.Is_Migrated__c ,Debit_Memo__r.Transaction_Type1__c, Debit_Memo__r.Transaction_Type1__r.AR_Transaction_Type_Name__c,
                Applied_Transaction__c,
                Receipt__r.id,Receipt__r.Name ,Receipt__r.Receipt_Name__c,Receipt__r.Customer_Name__c,Receipt__r.Exchange_Rate_Type__c,Receipt__r.Exchange_Rate__c,Receipt__r.Exchange_Rate_Date__c,Receipt__r.Receipt_Amount_Number__c,Receipt__r.Receipt_Amount_Project_Currency__c,Receipt__r.Receipt_Date__c, Receipt__r.Receipt_Number__c,Receipt__r.Currency__c,
                Receipt__r.Receipt_Method_Name__c, Receipt__r.Receipt_Method__r.Name, Receipt__r.GL_Date__c,Receipt__r.Payment_ReferenceId__c,
                Receipt__r.Customer_Unit__r.name,Receipt__r.Customer_Unit__r.Customer_Unit_Code__c,GL_Date__c,Trnasaction_Date__c,
                Receipt__r.Sales_Booking__r.Account__r.name , Receipt__r.Sales_Booking__r.Account__r.Account_Number__c ,
                Receipt__r.Sales_Booking__r.Project__r.Project_Code__c,
                Receipt__r.Is_Migrated__c,Receipt__r.Cheque__c,Receipt__r.Mode_of_Payment__c,
                Invoice_Item__r.Transaction_Type__c,Invoice_Item__r.Transaction_Type__r.AR_Transaction_Type_Name__c,OIC_Paas_Id__c
                
                FROM Transaction__c 
                WHERE id=:idLst
            ]);
        }
    
        //For Apply / UnApply Credit Memo
         public static map<Id, Transaction__c> getTransactionRecordsForCM(List<ID> idLst){
            return new map<Id, Transaction__c>([
                SELECT 
                Id, Name,CreatedBy.name,Sync_Transaction_to_Oracle__c,Amount_Number__c,Balance_Amount__c,CreatedDate,Invoie__c,Applied_Transaction__c,GL_Date__c,
                Invoice_Item__c, Invoice_Item__r.Invoice__c, Invoice_Item__r.Invoice__r.Name__c,  Invoice_Item__r.Invoice__r.Name,Invoice_Item__r.Invoice__r.Sales_Booking__r.name,
                Invoice_Item__r.Invoice__r.Transaction_Type__c,Invoice_Item__r.Invoice__r.Transaction_Type__r.AR_Transaction_Type_Name__c,
                
                Debit_Memo__c, Debit_Memo__r.Name, Debit_Memo__r.Invoice__c, Debit_Memo__r.Invoice__r.Sales_Booking__r.name,
                Debit_Memo__r.Customer_Unit__c,Debit_Memo__r.Customer_Unit__r.Sales_Booking__r.Name,Debit_Memo__r.Transaction_Type1__c,Debit_Memo__r.Transaction_Type1__r.AR_Transaction_Type_Name__c,

                Credit_Memo__r.Invoice__r.Sales_Booking__r.name, Credit_Memo__r.Invoice__r.Tax_Classification_Code__c, 
                Credit_Memo__r.Invoice__r.Name__c,

                Credit_Memo__c, Credit_Memo__r.Name, Credit_Memo__r.Exchange_Rate__c, Credit_Memo__r.Memo_Description__c, Credit_Memo__r.Oracle_Credit_Memo_Number__c, Credit_Memo__r.CreatedDate,Credit_Memo__r.Transaction_Type1__c,
                Credit_Memo__r.GL_Date__c, Credit_Memo__r.Credit_Amount_Number__c, Credit_Memo__r.Credit_Amount_inclusive_vat__c,Credit_Memo__r.Applied_Amount_Number__c, Credit_Memo__r.Currency__c,
                Credit_Memo__r.Customer_Unit__c,Credit_Memo__r.Customer_Unit__r.Name,Credit_Memo__r.Customer_Unit__r.Customer_Unit_Code__c,
                Credit_Memo__r.Customer_Unit__r.Account__r.Account_Number__c,Credit_Memo__r.Customer_Unit__r.Account__r.Name,Credit_Memo__r.Customer_Unit__r.Project__c,
                Credit_Memo__r.Customer_Unit__r.Project__r.name,Credit_Memo__r.Customer_Unit__r.Project__r.Project_Code__c, Credit_Memo__r.Credit_Memo_Date__c, 
                Credit_Memo__r.Transaction_Type__c,Credit_Memo__r.Transaction_Type__r.AR_Transaction_Type_Name__c,Credit_Memo__r.Vat__c,
                Credit_Memo__r.Is_Migrated__c, Debit_Memo__r.Is_Migrated__c,Invoice_Item__r.Invoice__r.Is_Migrated__c,
                Credit_Memo__r.Case__r.Buyer__c, Credit_Memo__r.Case__r.Buyer__r.Name, Credit_Memo__r.Case__r.Buyer__r.Buyer_Number__c,
                Invoice_Item__r.Transaction_Type__c,Invoice_Item__r.Transaction_Type__r.AR_Transaction_Type_Name__c,OIC_Paas_Id__c
                FROM Transaction__c 
                WHERE id=:idLst
            ]);
        }

        public static map<id,Credit_Memo__c> getCreditMemoRecords(List<ID> idLst){ //Credit_Memo__c
            return new map<id,Credit_Memo__c>( [
                SELECT 
                Id, Name,CreatedBy.name,Credit_Amount_Number__c,Credit_Amount_inclusive_vat__c,Applied_Amount_Number__c, Currency__c,Exchange_Rate__c,Memo_Description__c,Oracle_Credit_Memo_Number__c,CreatedDate,Transaction_Type1__c,
                Transaction_Type__c,Transaction_Type__r.AR_Transaction_Type_Name__c, Transaction_Type_Id__c,

                Customer_Unit__c,Customer_Unit__r.Name,  Customer_Unit__r.Customer_Unit_Code__c,Customer_Unit__r.Account__r.Account_Number__c,Customer_Unit__r.Account__r.Name,
                Customer_Unit__r.Project__c,Customer_Unit__r.Project__r.name,Customer_Unit__r.Project__r.Project_Code__c,Customer_Unit__r.Sales_Booking__r.name,
    
                Invoice__c, Invoice__r.Name,Invoice__r.Name__c,Invoice__r.Due_Amount__c , Invoice__r.Sales_Booking__r.name , Invoice__r.Payment_Term__r.Name,Invoice__r.Tax_Classification_Code__c ,
                Invoice__r.Transaction_Type__c, Invoice__r.Transaction_Type__r.AR_Transaction_Type_Name__c,Invoice__r.Payment_Term__r.Payment_Date__c,
                Invoice__r.Invoice_Due_Date__c, Invoice__r.GL_Date__c , GL_Date__c , Credit_Memo_Date__c,
                Invoice__r.Customer_Unit__r.Project__c, Invoice__r.Customer_Unit__r.Name, Invoice__r.Customer_Unit__r.Project__r.name, Invoice__r.Customer_Unit__r.Project__r.Project_Code__c, 
                Invoice__r.Customer_Unit__r.Account__r.Name, Invoice__r.Customer_Unit__r.Account__r.Account_Number__c,

                Debit_Memo__c,  Debit_Memo__r.name, Debit_Memo__r.Invoice__c, Debit_Memo__r.Invoice__r.Customer_Unit__r.Name, Debit_Memo__r.Invoice__r.Customer_Unit__r.Project__c, Debit_Memo__r.Invoice__r.Customer_Unit__r.Project__r.name, 
                Debit_Memo__r.Invoice__r.Customer_Unit__r.Project__r.Project_Code__c, Debit_Memo__r.Invoice__r.Customer_Unit__r.Account__r.Name, Debit_Memo__r.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c,
                Debit_Memo__r.Invoice__r.Sales_Booking__r.name, Debit_Memo__r.Invoice__r.Tax_Classification_Code__c,Debit_Memo__r.Transaction_Type1__r.AR_Transaction_Type_Name__c,Debit_Memo__r.Transaction_Type1__c,
                Is_Migrated__c,Invoice__r.Is_Migrated__c,Debit_Memo__r.Is_Migrated__c,
                
                Case__r.Buyer__c, Case__r.Buyer__r.Name, Case__r.Buyer__r.Buyer_Number__c, Vat__c,
                Sync_Cancellation_To_Oracle__c,Cancellation_GL_Date__c,
                Due_Amount__c, Immediate_Registration_fees__c,
                Credit_Memo_Type__c, Transaction_Type_2__c, Transaction_Type_2__r.AR_Transaction_Type_Name__c,
                Invoice__r.Transaction_Type2__c,Invoice__r.Transaction_Type2__r.AR_Transaction_Type_Name__c,
                Case__c,Case__r.Existing_Customer_Unit__c,Case__r.Existing_Customer_Unit__r.Project__c,Case__r.Existing_Customer_Unit__r.Project__r.Project_Code__c,
                Case__r.New_Customer_Unit__c,Case__r.New_Customer_Unit__r.Project__c,Case__r.New_Customer_Unit__r.Project__r.Project_Code__c,
                (SELECT Id,    Total_Due_Amount_inclusive_vat__c,
                                                                                                                                               Amount__c,
                                                                                                                                               Transaction_Type__c,
                                                                                                                                               Transaction_Type__r.AR_Transaction_Type_Name__c,
                                                                                                                                               Item_Type__c
                                                                                                                                               FROM Credit_Memo_Items__r) 
                FROM Credit_Memo__c 
                WHERE id=:idLst
            ]); //Sync_Cancellation_To_Oracle__c,Cancellation_GL_Date__c Added by Komal S
        }

        public static map<Id, Debit_Memo__c> getDebitMemoRecords(List<ID> idLst){ //Debit_Memo__c
            return new map<Id, Debit_Memo__c>( [
                SELECT 
                Id, Name,CreatedBy.name, Debit_Amount_Number__c, Applied_Amount_Number__c, Currency__c,Exchange_Rate__c, Memo_Description__c, Oracle_Debit_Memo_Number__c, CreatedDate, Transaction_Type__c,
                Customer_Unit__c,Customer_Unit__r.Name,  Customer_Unit__r.Customer_Unit_Code__c,Customer_Unit__r.Account__r.Account_Number__c,Customer_Unit__r.Account__r.Name,
                Customer_Unit__r.Project__c,Customer_Unit__r.Project__r.name,Customer_Unit__r.Project__r.Project_Code__c, Customer_Unit__r.Sales_Booking__r.Name,
                Tax_Classification_Code__c,Transaction_Type1__c,Transaction_Type_Id__c , Transaction_Type1__r.AR_Transaction_Type_Name__c,
                Invoice__c, Invoice__r.name,Invoice__r.Due_Amount__c , Invoice__r.Sales_Booking__r.name , Invoice__r.Payment_Term__r.Name,Invoice__r.Tax_Classification_Code__c ,
                 Invoice__r.Transaction_Type__r.AR_Transaction_Type_Name__c,Invoice__r.Payment_Term__r.Payment_Date__c,
                Invoice__r.Invoice_Due_Date__c, Invoice__r.GL_Date__c  ,GL_Date__c , Debit_Memo_Date__c,Is_Migrated__c,

                Invoice__r.Customer_Unit__r.Account__r.Name,Invoice__r.Customer_Unit__r.Account__r.Account_Number__c, Invoice__r.Customer_Unit__r.Project__r.Project_Code__c, Invoice__r.Customer_Unit__r.Customer_Unit_Code__c , Invoice__r.Customer_Unit__r.Sales_Booking__r.Name,
                Invoice__r.Customer_Unit__r.Name,

                EOI__c, EOI__r.Account__r.Name, EOI__r.Account__r.Account_Number__c, EOI__r.Project__r.Project_Code__c,EOI__r.Name,
                Sync_Cancellation_To_Oracle__c,Cancellation_GL_Date__c,
                Debit_Memo_Type__c ,Case__c,Case__r.Existing_Customer_Unit__c,Case__r.Existing_Customer_Unit__r.Project__c,Case__r.Existing_Customer_Unit__r.Project__r.Project_Code__c,
                Case__r.New_Customer_Unit__c,Case__r.New_Customer_Unit__r.Project__c,Case__r.New_Customer_Unit__r.Project__r.Project_Code__c,
                Credit_Memo__c,Credit_Memo__r.Customer_Unit__c,Credit_Memo__r.Customer_Unit__r.Project__c,Credit_Memo__r.Customer_Unit__r.Project__r.Project_Code__c,Debit_Memo_Amount_Project_Currency__c


                FROM Debit_Memo__c 
                WHERE Id=:idLst
            ]); //Sync_Cancellation_To_Oracle__c,Cancellation_GL_Date__c Added by Komal S
        }

        public static map<id,Commission_Detail__c> getCommissionRecords(List<ID> idLst){ //Credit_Memo__c
            return new map<id,Commission_Detail__c>( [
                SELECT 
                Id, Name,CreatedBy.name,Type__c,Broker_Name__c,/*Broker_Commission_Amount__c*/ Broker_Commission_Amount_Formula__c,Broker_Commission_Percent__c, createdDate,Deal_Date__c,Payment_Status__c,
                Customer_Unit__c,Customer_Unit__r.Name,  Customer_Unit__r.Customer_Unit_Code__c,
                Customer_Unit__r.Account__r.Account_Number__c,Customer_Unit__r.Account__r.Name,
                Sales_Booking__r.Account__r.Account_Number__c,Sales_Booking__r.Account__r.Name, 
                Sales_Booking__c,Sales_Booking__r.Agency__r.Name, Sales_Booking__r.Agency__r.Address_Line_1__c ,Sales_Booking__r.Agency__r.Address_Line_2__c, 
                
                Sales_Booking__r.Project__r.name, Sales_Booking__r.Project__r.Project_Code__c, 
                Sales_Booking__r.Project__r.Operating_Unit__c,Sales_Booking__r.Project__r.Operating_Unit__r.Name, Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
                Commission_Scheme__c,Commission_Scheme__r.name 
    
                FROM Commission_Detail__c 
                WHERE id=:idLst
            ]);
        }
        /*get commission payable records based on Ids */
        public static map<id,CommissionPayable__c> getCommissionPayables(List<ID> idLst){    //K1
            return new map<id,CommissionPayable__c>( [
                    SELECT 
                    Id,Agency__c,CreatedDate,CreatedBy.name,AmountPaid__c,Commission_Amount__c,Commission_Percent__c,Broker_Commission_Amount_With_VAT__c,CommissionDetail__c,ModeOfPayment__c,Name,Remark__c,Status__c,User__c  ,CommissionDetail__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name,Agency__r.Name, Agency__r.OracleSupplierID__c, Agency__r.Address_Line_1__c, CommissionDetail__r.Sales_Booking__r.Project__r.name,
                    CommissionDetail__r.Name,Agency__r.Address_Line_2__c,CommissionDetail__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,CommissionDetail__r.Sales_Booking__r.Project__r.OracleProjectId__c,CommissionDetail__r.Sales_Booking__r.Project__r.Project_Code__c, 
                    CommissionDetail__r.Type__c,CommissionDetail__r.Customer_Unit__r.Name,User__r.Name,User__r.Alias, User__r.OracleSupplierID__c,
                    CommissionDetail__r.Customer_Unit__r.Account__r.name ,CommissionDetail__r.Supplier_Invoice_Date__c, CommissionDetail__r.Supplier_Invoice_Number__c, Agency__r.Country1__c,Agency__r.Cities__c
                    ,Tax_Classification_Codes__c,User__r.Country,CommissionDetail__r.RecordType.Name,
                    Agency__r.Jurisdiction__c,CommissionDetail__r.Sales_Booking__c
                    FROM CommissionPayable__c  
                    WHERE id=:idLst
            ]);
        }
    
    
    
        public static map<id,Agency__c> getAgencyRecords(List<ID> idLst){
            return new map<id,Agency__c>([
                SELECT 
                Id, Name ,CreatedBy.name,Company_Email__c,Country_Code__c,Company_Phone__c,CreatedDate,IBAN_Number__c,IFSC_Code__c,Interested_Project__c,Nationality__c,Agency_SubType__c,
                Bank_Name__c,Bank_Branch_Name__c,Bank_Account_Number__c , Agency_Onboarding__c, Trade_License_Expiry__c,Commission__c,RERA_License_Expiry__c,Contract_Effective_Date__c,
                Trade_License_Number__c, Address_Line_1__c,Address_Line_2__c,PO_Box__c,City1__c,Country1__c,Related_Entity__c,Related_Entity__r.Name,Related_Entity__r.Legal_Entity_Name__c,
                Company_Trade_License_Registration_Type__c,Synced_Broker_Agreements__c,OracleSupplierID__c,Bank_Synced_with_Oracle__c,
                Last_Name__c, First_Name__c ,TRN__c ,Bank_Currency__c, FusionBranchID__c,Swift_Code__c, FusionBanknameID__c, Address_With_Country__c, Cities__c
                FROM Agency__c
                WHERE id=:idLst  
            ]);
        }
//AND Synced__c = false
        // Added by Akshay
        public static map<id,User> getUserRecords(List<ID> idLst){
            return new map<id,User>([
                SELECT ID, Username,LastName,FirstName,MiddleName,Name,Alias, Contact.Name,Account.Name,CompanyName,Division,Department,Title,Street,City,State,PostalCode,Country,Latitude,Longitude, 
                Address,Email,SenderEmail,SenderName,Phone,MobilePhone,isActive,AccountId,ContactId,Country__c,OracleSupplierID__c  
                
                FROM User WHERE id=:idLst 
            ]);
        }
//AND Synced__c = false
        public static map<id,Account> getAccountRecords(List<ID> idLst){
            return new map<id,Account>([
                SELECT Id, Name,CreatedBy.name, LastName, FirstName, MiddleName,RecordTypeId,BillingStreet,BillingState, BillingPostalCode,BillingCountry,Phone,
                AccountNumber,PersonEmail,PersonDepartment,Bank_Account_Number__c,Bank_Name__c,City__c,Country__c,Date_of_Birth__c,Email_Address__c,
                Nationality__c,Postal_Code__c,Address_Line_1__c,Oracle_Account_Number__c, Trade_License_Emirates__c,Trade_License_Expiry_Date__c,
                Mobile_Number__c,Trade_License_Number__c,UAE_Residence__c,Unregistered_Broker_Name__c,IBAN_Number__c, OracleSupplierID__c,
                Country_of_Residence__c from Account WHERE id=:idLst
            ]);
        }
        
      
        //  PDC__c >> Customer_Unit__c >> Sales_Booking__c
        /*public static map<id,PDC__c> getPDCRecords(List<ID> idLst){
            return new map<id,PDC__c>([
                SELECT 
                Id, Name ,  CreatedDate,
                Customer_Unit__c,Customer_Unit__r.Name,  Customer_Unit__r.Customer_Unit_Code__c,
                Customer_Unit__r.Sales_Booking__r.Project__r.name, Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c, Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__c 
                
                FROM PDC__c 
                WHERE id=:idLst
            ]);
        }*/
    
        
        public static map<id,Case> getServiceRequestRecords(List<ID> idLst){
            return new map<id,Case>([
                SELECT Id,CaseNumber, AccountId, Account.Trade_License_Expiry_Date__c, Account.City__c, Account.Trade_License_Number__c, 
                Receipt__r.Bank_Account_Number__c, Receipt__r.Bank_Branch__c, Account.LastName, Account.Mobile_Number__c, Account.Country__c,
                Account.Address_Line_1__c, Account.Address_Line_2__c, Account.Name, Account.Country_of_Residence__c, Refund_Mode_Of_Payment__c,
                Account.Email_Address__c, Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c, 
                Account.FirstName, Receipt__c, Receipt__r.Account_IBAN__c, Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name, 
                Existing_Customer_Unit__r.Name, Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Name, Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c, Receipt__r.Name, 
                Receipt__r.Refund_Amount__c, Receipt__r.Receipt_Type__c, Receipt__r.Amount_Refunded_Date__c,Tax_Classification_Code__c,
                Refund_Amount__c, CreatedDate ,Account.OracleSupplierID__c , Currency__c,FusionBranchID__c,Account_IBAN__c,Swift_Code__c,FusionBanknameID__c,Bank_Account_Number__c,
                
                EOI__c, EOI__r.Project__r.Operating_Unit__r.Name,EOI__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,EOI__r.Project__r.Project_Code__c,
                EOI__r.Name, EOI__r.Project__c,EOI__r.Project__r.Operating_Unit__c
                FROM Case WHERE id=:idLst
            ]);
        }
    
        // public static map<id,Invoice__c> getFGRRecords(List<ID> idLst){
        //     return new map<id,Invoice__c>([
        //         SELECT Name, Id, Invoice_Status__c, Invoice_Type__c, Invoice_Due_Date__c, Amount_Paid__c, BalanceToPay__c
        //         /*
        //         Customer_Name__c, Customer_Unit__r.Name, BusinessUnit__r.Name, Payment_Term__r.Name, CreatedDate,
        //         Fixed_Guaranteed_Returns__r.Name, Sales_Booking__r.Name, Sales_Booking__c, Customer_Unit__c,

        //         Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name, Sales_Booking__r.Project__r.Operating_Unit__r.Name,
        //         Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c, Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
        //         Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c, Sales_Booking__r.Project__r.Project_Code__c,

        //         FGR_Payment_Schedule__c, FGR_Payment_Schedule__r.Name, FGR_Payment_Schedule__r.Due_Date__c, 
        //         FGR_Payment_Schedule__r.FGR_Amount__c, FGR_Payment_Schedule__r.Fixed_Guaranteed_Returns__c, 
        //         FGR_Payment_Schedule__r.Fixed_Guaranteed_Returns__r.Name, FGR_Payment_Schedule__r.Handover_Date__c, 
        //         FGR_Payment_Schedule__r.Installment_No__c, FGR_Payment_Schedule__r.Invoiced__c, 
        //         FGR_Payment_Schedule__r.Paid__c, FGR_Payment_Schedule__r.Start_Date__c, FGR_Payment_Schedule__r.Status__c,

        //         Fixed_Guaranteed_Returns__c, Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c, Fixed_Guaranteed_Returns__r.Account__r.Name,
        //         Fixed_Guaranteed_Returns__r.Account_Currency_Type__c, Fixed_Guaranteed_Returns__r.Account_Holder_Name__c, Fixed_Guaranteed_Returns__r.Account_Name__c, 
        //         Fixed_Guaranteed_Returns__r.Account_Number__c, Fixed_Guaranteed_Returns__r.Bank_Name__c, Fixed_Guaranteed_Returns__r.Branch_Name__c, 
        //         Fixed_Guaranteed_Returns__r.IBAN__c,Fixed_Guaranteed_Returns__r.Mode_of_Payment__c, Fixed_Guaranteed_Returns__r.Swift_Code__c,
        //         Fixed_Guaranteed_Returns__r.FusionBranchID__c, Fixed_Guaranteed_Returns__r.FusionBanknameID__c
        //        */  FROM Invoice__c WHERE id=:idLst
        //     ]);
        // }
        public static map<id,AP_Invoice__c> getFGRRecords(List<ID> idLst){
            return new map<id,AP_Invoice__c>([
                SELECT Name, Id, Invoice_Type__c, Due_Amount__c, Due_Date__c, Amount_Paid__c, Balance_To_Pay__c, Billing_Date__c, GL_Date__c, //Invoice_Status__c
                
                Customer_Unit__r.Name, CreatedDate,  //Customer_Name__c,  BusinessUnit__r.Name, Payment_Term__r.Name,
                Fixed_Guaranteed_Returns__r.Name, Sales_Booking__r.Name, Sales_Booking__c, Customer_Unit__c,
                
                Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name, Sales_Booking__r.Project__r.Operating_Unit__r.Name,
                Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c, Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
                Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c, Sales_Booking__r.Project__r.Project_Code__c,
                Sales_Booking__r.Project__r.Name, Customer_Unit__r.Sales_Booking__r.Project__r.Name, Customer_Unit__r.Sales_Booking__r.Inventory__r.Name,
                Customer_Unit__r.Sales_Booking__r.Inventory__c, Sales_Booking__r.Inventory__r.Name, Sales_Booking__r.Inventory__c,
                
                FGR_Payment_Schedule__c, FGR_Payment_Schedule__r.Name, FGR_Payment_Schedule__r.Due_Date__c, 
                FGR_Payment_Schedule__r.FGR_Amount__c, FGR_Payment_Schedule__r.Fixed_Guaranteed_Returns__c, 
                FGR_Payment_Schedule__r.Fixed_Guaranteed_Returns__r.Name, FGR_Payment_Schedule__r.Handover_Date__c, 
                FGR_Payment_Schedule__r.Installment_No__c, FGR_Payment_Schedule__r.Invoiced__c, 
                FGR_Payment_Schedule__r.Paid__c, FGR_Payment_Schedule__r.Start_Date__c, FGR_Payment_Schedule__r.Status__c,
                
                Fixed_Guaranteed_Returns__c, Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c, Fixed_Guaranteed_Returns__r.Account__r.Name,
                Fixed_Guaranteed_Returns__r.Account__r.Country__c, Fixed_Guaranteed_Returns__r.Account__r.City__c, Fixed_Guaranteed_Returns__r.Account__c,
                
                Fixed_Guaranteed_Returns__r.Account_Currency_Type__c, Fixed_Guaranteed_Returns__r.Account_Holder_Name__c, Fixed_Guaranteed_Returns__r.Account_Name__c, 
                Fixed_Guaranteed_Returns__r.Account_Number__c, Fixed_Guaranteed_Returns__r.Bank_Name__c, Fixed_Guaranteed_Returns__r.Branch_Name__c, 
                Fixed_Guaranteed_Returns__r.IBAN__c,Fixed_Guaranteed_Returns__r.Mode_of_Payment__c, Fixed_Guaranteed_Returns__r.Swift_Code__c,
                Fixed_Guaranteed_Returns__r.FusionBranchID__c, Fixed_Guaranteed_Returns__r.FusionBanknameID__c
                FROM AP_Invoice__c WHERE id=:idLst
            ]);
        }


        public static map<id,Case> getCommissionPayableRecords(List<ID> idLst){
            return new map<id,Case>([
                SELECT Id, AccountId, Account.Trade_License_Expiry_Date__c, Account.City__c, Account.Trade_License_Number__c, 
                Receipt__r.Bank_Account_Number__c, Receipt__r.Bank_Branch__c, Account.LastName, Account.Mobile_Number__c, 
                Account.Address_Line_1__c, Account.Address_Line_2__c, Account.Name, Account.Country_of_Residence__c, 
                Account.Email_Address__c, Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c, 
                Account.FirstName, Receipt__c, Receipt__r.Account_IBAN__c, Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name, 
                Existing_Customer_Unit__r.Name, Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Name, Receipt__r.Name, 
                Receipt__r.Refund_Amount__c, Receipt__r.Receipt_Type__c, Receipt__r.Amount_Refunded_Date__c 
                FROM Case WHERE id=:idLst
            ]);
        }
    
    // Added by Vikas - 24/02/2026 Start
    public static map<Id,AP_Invoice__c> getAPInvoiceRecords(List<ID> idLst) {   
        return new map<id,AP_Invoice__c>([
            SELECT Id, Name, Amount_Paid__c, Billing_Date__c, Case__c, Commission_Payable__c, Currency__c, 
                Customer_Unit__c, Due_Amount__c, Due_Date__c, EOI__c, GL_Date__c, Invoice_Category__c, 
                Invoice_Description__c, Invoice_Type__c, Sales_Booking__c, Transaction_Type__c, is_FGR__c, 
                Balance_To_Pay__c, Invoice_Status__c, FGR_Payment_Schedule__c, Fixed_Guaranteed_Returns__c, 
                Account__c, Oracle_Invoice_Id__c, Bank_Synced_with_Oracle__c, Business_Unit__c, Legal_Entity__c, 
            Refund_Amount__c, Invoice_Date__c, Accounting_Date__c, Account__r.OracleSupplierID__c, Account__r.Name,
            Case__r.Existing_Customer_Unit__c,
            Case__r.Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
            Case__r.EOI__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
            Case__r.Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c,
            Case__r.EOI__r.Project__r.Project_Code__c,
            Case__r.Receipt__r.Name,
            Case__r.Tax_Classification_Code__c,
            Case__r.EOI__r.Name,
            Case__r.Existing_Customer_Unit__r.Name
            FROM AP_Invoice__c 
            WHERE id=:idLst
        ]);
    }
    // Added by Vikas - 24/02/2026 End
    
    public static map<Id,Merchant_Settlement__c> getMerchantStatementRecords(List<Id> idLst){
            return new map<id,Merchant_Settlement__c>([
                SELECT Id, Name, CreatedDate, Currency__c, Gross_Amount__c,Net_Amount__c,Bank_Transaction__c,
                       Bank_Transaction__r.Customer_Reference__c,Transaction_Date__c,Commission_Amount__c,
                       Bank_Transaction__r.Reference_ID__c,VAT_Amount__c
                FROM Merchant_Settlement__c 
                WHERE Id IN :idLst
            ]);
   }
   
   public static map<Id,AP_Credit_Memo__c> getAPCMRecords(List<Id> idLst){
            return new map<id,AP_Credit_Memo__c>([
                SELECT Id, Name, AP_Invoice__c, AP_Credit_Amount__c, Case__c, GL_Date__c,
                       Billing_Date__c,Customer_Unit__c,Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name,
                       Sales_Booking__r.Project__r.Operating_Unit__r.Name,
                       Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
                       Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
                       Customer_Unit__r.Sales_Booking__r.Project__r.Name,
                       Sales_Booking__r.Project__r.Name,
                       Customer_Unit__r.Name,
                       AP_Invoice__r.Fixed_Guaranteed_Returns__r.Account__r.Name,
                       AP_Invoice__r.Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c,
                       AP_Invoice__r.Fixed_Guaranteed_Returns__r.Account__c,
                       AP_Invoice__r.FGR_Payment_Schedule__r.Name,
                       AP_Invoice__r.Name,
                       Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c,
                       Sales_Booking__r.Project__r.Project_Code__c                       
                FROM AP_Credit_Memo__c WHERE Id IN :idLst
            ]);
   }
}