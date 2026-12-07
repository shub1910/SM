public class TestDataFactoryClass {
    
    public static account getAccount(){
        Account acc = new Account();
        acc.Name = 'Test';
        insert acc;
        return acc;
    }
    
    public static Lead getLead(){
        Lead ld = new Lead();
        ld.LastName = 'Test';
        ld.Status = 'New';
        ld.Email = 'test@test.com';
        ld.MobilePhone = '12345678';
        
        ld.OwnerId = userInfo.getuserId();
        insert ld;
        return ld;
    }
    
    public static List<Account> CreateAccountRecord(Integer noOfRecords, Boolean isInsert) {
        List<Account> accountList = new List<Account>();
        for (Integer i=0; i <= noOfRecords ; i++) {
            Account acc = new Account();
            acc.Name = 'test Acc ' + i;
            acc.Email_Address__c = 'account'+Datetime.now().date().day()+Datetime.now().time().second()+ '@gmail.com';
            acc.Phone = '1236812'+i;
            acc.Oracle_Account_Number__c = '3753275235'+i;
            acc.Address_Line_1__c = 'Jumeirah Bay X2';
            acc.City__c = 'Dubai';
            acc.Country__c = 'United Arab Emirates';
            acc.Postal_Code__c = '338339';
            acc.TRN__c = '100023103300003';
            accountList.add(acc);
        }
        if (isInsert) {
            Insert accountList;
        }
        return accountList;
    }
    
    public static List<Contact> createContact(Integer noOfRecords, Boolean isInsert, String accountId) {
        List<Contact> contactList = new List<Contact>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Contact con = new Contact();
            con.FirstName = 'Test';
            con.Lastname = 'McTesty';
            con.AccountId = accountId;
            con.Email = System.now().millisecond() + 'test@test.com';
            contactList.add(con);
        }
        if (isInsert) {
            insert contactList;
        }
        return contactList;
    }
    
    public static List<Project__c> createProjectRecord(Integer noOfRecords, Boolean isInsert) {
        List<Project__c> projectList = new List<Project__c>();
        for (Integer i=0; i <= noOfRecords ; i++) {
            Project__c project = new Project__c();
            project.Name = 'Test Project '+i;
            project.Project_Code__c = 'XYLnml'+i;
            project.Master_Developer__c = 'Business Bay LLC';
            project.Project_Code__c = 'OM_AIDAA'+i;
            project.Country__c = 'Oman';
            projectList.add(project);
        }
        if (isInsert) {
            Insert projectList;
        }
        return projectList;
    }
    
    public static List<Building__c> createBuildingRecord(Integer noOfRecords,Id projId, Boolean isInsert) {
        List<Building__c> buildingList = new List<Building__c>();
        for (Integer i=0; i <= noOfRecords ; i++) {
            Building__c building = new Building__c();
            building.Name = 'Test building '+i;
            building.Project__c = projId;
            buildingList.add(building);
        }
        if (isInsert) {
            Insert buildingList;
        }
        return buildingList;
    }
    
     public static List<Floor__c> createFloorRecord(Integer noOfRecords,Id buildingId, Id projId, Boolean isInsert) {
        List<Floor__c> FloorList = new List<Floor__c>();
        for (Integer i=0; i <= noOfRecords ; i++) {
            Floor__c Floor = new Floor__c();
            Floor.Name = 'Test Floor '+i;
            Floor.Building__c = buildingId;
            Floor.Alias__c = 'Test Floor '+i;
            Floor.Floor_Code__c = 'DPFL0'+i;
            Floor.Project__c = projId;
            FloorList.add(Floor);
        }
        if (isInsert) {
            Insert FloorList;
        }
        return FloorList;
    }
    
    public static List<Inventory__c> createInventoryRecords(Integer noOfRecords,Id projId,Id builId, Boolean isInsert) {
        List<Inventory__c> invList = new List<Inventory__c>();
        for (Integer i=0; i <= noOfRecords ; i++) {
            Inventory__c inv = new Inventory__c();
            //inv.Name = 'Test building '+i;
            inv.Project__c = projId;
            inv.Building__c = builId;
            inv.Unit_Name__c = 'UOT-31-3102A';
            inv.Approval_Status__c = 'Approved';
            invList.add(inv);
        }
        if (isInsert) {
            Insert invList;
        }
        return invList;
    }
    
    public static List<Customer_Unit__c> createUnitRecord(Id accountId, Id projectId, Id buildingId,Id InvenId,Id sbId, Integer noOfRecords, Boolean isInsert) {
        List<Customer_Unit__c> unitList = new List<Customer_Unit__c>();
        for (Integer i=0; i <= noOfRecords ; i++) {
            Customer_Unit__c unit = new Customer_Unit__c();
        //    unit.Name = 'test unit';
            unit.Account__c = accountId;
            unit.Building__c = buildingId;
            unit.Project__c = projectId;
            unit.Inventory__c = InvenId;
            unit.Sales_Booking__c = sbId;
            unitList.add(unit);
        }
        if (isInsert) {
            Insert unitList;
        }
        return unitList;
    }
    
    public static List<Sales_Booking__c> createSalesBookingRecord(Id LId, Id accountId, Id projectId, Integer noOfRecords, Boolean isInsert) {
        List<Sales_Booking__c> sbList = new List<Sales_Booking__c>();
        for (Integer i=0; i <= noOfRecords ; i++) {
            Sales_Booking__c sb = new Sales_Booking__c();
            sb.Last_Name__c = 'Test '+i;
            sb.Lead__c = Lid;
            sb.Account__c = accountId;
            //sb.Deal_Status__c ='Booking Under Approval';
            sb.Project__c = projectId;
           
            sbList.add(sb);
        }
        if (isInsert) {
            Insert sbList;
        }
        return sbList;
    }
    
    public static List<Invoice__c> createInvoices(Id unitId, Id salesBookingId, Integer noOfRecords, Boolean isInsert){
        List<Invoice__c> inoviceList = new List<Invoice__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Invoice__c invoice = new Invoice__c();
            invoice.Customer_Unit__c = unitId;
            invoice.Sales_Booking__c = salesBookingId;
            // invoice.GL_Account__c = receivableId;
            inoviceList.add(invoice);
        }
        if (isInsert) {
            Insert inoviceList;
        }
        return inoviceList;
    }
    
    public static List<Invoice_Item__c> createInvoiceItem(Id invoiceId, Integer noOfRecords, Boolean isInsert) {
        List<Invoice_Item__c>  invoiceItemList = new List<Invoice_Item__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Invoice_Item__c item = new Invoice_Item__c();
            item.Invoice__c = invoiceId;
         //   item.Item_Type__c = 'Installment';
            item.Due_Amount_Number__c = 10000;
            item.VAT__c = 5;
            invoiceItemList.add(item);
        }
        if (isInsert) {
            Insert invoiceItemList;
        }
        return invoiceItemList;
    }
    
    public static List<Receipt__c> createReceipts(Id unitId, Id salesBookingId, Integer noOfRecords, Boolean isInsert) {
        List<Receipt__c> receiptList = new List<Receipt__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Receipt__c receipt = new Receipt__c();
            receipt.Customer_Unit__c = unitId;
            receipt.Receipt_Category__c = 'DP';
            receipt.Receipt_Amount_Number__c = 100; 
            receipt.Receipt_Date__c = System.today();
            receipt.Mode_of_Payment__c = 'Cash';
            receipt.Currency__c = 'AED';
            receipt.Sales_Booking__c = salesBookingId;
            receiptList.add(receipt);
        }
        if (isInsert) {
            Insert receiptList;
        }
        return receiptList;
    }
    
    public static List<Transaction__c> createTransactions(Id recId, Id InvLineId, Integer noOfRecords, Boolean isInsert){
        List<Transaction__c> transList = new List<Transaction__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Transaction__c tran = new Transaction__c();
            tran.Amount_Number__c = 1000;
            tran.Invoice_Item__c = InvLineId;
            tran.Receipt__c = recId;
			transList.add(tran);           
        }
        if (isInsert) {
            Insert transList;
        }
        return transList;
    }
    
    public static List<Operating_Units__c> createOperatingUnits(Integer noOfRecords, Boolean isInsert){
        List<Operating_Units__c> operatingUnits = new List<Operating_Units__c>();
        for(Integer i = 0;i< noOfRecords;i++){
            Operating_Units__c operatingUnit = new Operating_Units__c();
         //   operatingUnit.Name = 'DAR AL ARKAN PROPERTIES LLC';
            operatingUnits.add(operatingUnit);
        }
        if(isInsert){
            insert operatingUnits;
        }
        return operatingUnits;
    }

    public static List<Agency__c> createAgencies(Integer noOfRecords, Boolean isInsert){
        List<Agency__c> agencies = new List<Agency__c>();
        Id recTypeId = Schema.SObjectType.Agency__c.getRecordTypeInfosByDeveloperName().get('Individual').getRecordTypeId();
        for(Integer i = 0;i< noOfRecords;i++){
            Agency__c agency = new Agency__c();
            agency.Name = 'ABC RealEstate'+i;
            agency.RecordTypeId = recTypeId;
            agency.Agency_Number__c = 'IA-A-0281'+i;
            agency.Email__c = 'test@tsting'+i+'.com';
            agency.Phone_Number__c = '987654321'+i;
            agencies.add(agency);
        }
        if(isInsert){
            insert agencies;
        }
        return agencies;
    }
    
    public static List<EOI__c> createEOIs(Integer noOfRecords, Boolean isInsert,Id projectId,Id agencyId){
        List<EOI__c> eois = new List<EOI__c>();
        for(Integer i = 0;i< noOfRecords;i++){
            EOI__c eoi = new EOI__c();
            eoi.Email_Address__c = 'john.doe@gmail.com';
            eoi.First_Name__c = 'John';
            eoi.Last_Name__c = 'Doe';
            eoi.First_Applicant_Address__c = 'Jumeirah Bay X2';
            eoi.Company_Name__c='DX FututreTech';
            eoi.Project__c = projectId;
            eoi.Country__c = 'United Arab Emirates';
            eoi.Country_of_Residence__c = 'United Arab Emirates'; //K1
            eoi.City__c = 'Dubai';
            eoi.Country_Code__c='United Arab Emirates: 971';
            eoi.Mobile__c ='145540262';
            eoi.Buyer_Type__c ='Individual';
            eoi.Passport__c = 'WIC2005';
            eoi.Passport_Expiry_Date__c = System.today();
            eoi.Trade_License_Number__c = 'IW36356';
            eoi.Trade_License_Expiry_Date__c = System.today();
            eoi.Agency_Name__c = agencyId;
            eoi.Resident_Type__c  = 'UAE';
            eoi.Passport_No__c  = 'WIC2005';
            eoi.Postal_Code__c = '338339';
            eoi.Mode_of_Payment__c = 'Cash';
            eois.add(eoi);
        }
        if(isInsert){
            insert eois;
        }
        return eois;
    }

    public static List<Customer_Unit__c> createCustomerUnits2(Id projectId, Id salesBookingId, Integer noOfRecords, Boolean isInsert){
        List<Customer_Unit__c> customerUnitList = new List<Customer_Unit__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Customer_Unit__c unit = new Customer_Unit__c();
            unit.Project__c	 = projectId;
            unit.Sales_Booking__c = salesBookingId;
            customerUnitList.add(unit);
        }
        if (isInsert) {
            Insert customerUnitList;
        }
        return customerUnitList;
    }

    public static List<Receipt_Method__c> createReceiptMethod(Integer noOfRecords, Boolean isInsert){
        List<Receipt_Method__c> receiptMethodList = new List<Receipt_Method__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Receipt_Method__c receiptMethod = new Receipt_Method__c();
            receiptMethod.Name__c	 = 'RM'+i;
            receiptMethod.Receipt_Method_ID__c = 'RMID'+i;
            receiptMethodList.add(receiptMethod);
        }
        if (isInsert) {
            Insert receiptMethodList;
        }
        return receiptMethodList;
    }

    public static List<Advance__c> createAdvances(Id unitId, Id salesBookingId, Integer noOfRecords, Boolean isInsert) {
        List<Advance__c> advanceList = new List<Advance__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Advance__c advance = new Advance__c();
            advance.Customer_Unit__c = unitId;
            advance.Adv_Amount_Number__c  = 40000;
            advance.Exchange_Rate__c = 1;
            advance.Allocated_Amount_Number__c = 5000;
            advance.Advance_Date__c = System.today();
            advance.Mode_of_Payment__c = 'Cash';
            advance.Currency__c = 'AED';
            advance.Sales_Booking__c = salesBookingId;
            advanceList.add(advance);
        }
        if (isInsert) {
            Insert advanceList;
        }
        return advanceList;
    }
    
    public static List<Credit_Memo__c> createCreditMemo(Id unitId, Integer noOfRecords, Boolean isInsert) {
        List<Credit_Memo__c> creditList = new List<Credit_Memo__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Credit_Memo__c creditMemo = new Credit_Memo__c();
            creditMemo.Currency__c = 'AED';
            creditMemo.Customer_Unit__c = unitId;
            creditMemo.Credit_Amount_Number__c = 100;
            creditList.add(creditMemo);
        }
        if (isInsert) {
            Insert creditList;
        }
        return creditList;
    }

    public static List<Case> createCase(Integer noOfRecords, Boolean isInsert,Id salesBookingId){

        List<Case> caseIdList = new List<Case>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Case caseRecord = new Case();
            caseRecord.Sales_Booking__c = salesBookingId;
            caseIdList.add(caseRecord);
        }
        if (isInsert) {
            Insert caseIdList;
        }
        return caseIdList;
    }

    public static List<Case> createCase(Integer noOfRecords, Boolean isInsert,Id existingsalesBookingId,Id newSalesBookingId){

        List<Case> caseIdList = new List<Case>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Case caseRecord = new Case();
            caseRecord.Sales_Booking__c = existingsalesBookingId;
            caseRecord.New_Sales_Booking__c = newSalesBookingId;
            caseIdList.add(caseRecord);
        }
        if (isInsert) {
            Insert caseIdList;
        }
        return caseIdList;
    }

    public static List<Buyer__c> createBuyer(Integer noOfRecords, Boolean isInsert,Id salesBookingId){

        List<Buyer__c> buyerList = new List<Buyer__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Buyer__c buyer = new Buyer__c();
            buyer.Buyer_Type__c = 'Individual';
            buyer.Primary_Party__c = true;
            buyer.First_Name__c = 'DAR';
            buyer.Last_Name__c = 'Alarkhan';
            buyer.First_Name_Arabic__c = 'خان';
            buyer.Arabic_Last_Name__c = 'دارال';
            buyer.Sales_Booking__c = salesBookingId;
            buyerList.add(buyer);
        }
        if (isInsert) {
            Insert buyerList;
        }
        return buyerList;
    }

    //Added by Anuradha Kakade
    public static Lead createLead(String lastName, String status, String email, String mobilePhone) {
        Lead ld = new Lead();
        ld.LastName = lastName != null ? lastName : 'Test';
        ld.Status = status != null ? status : 'New';
        ld.Email = email != null ? email : 'test@test.com';
        ld.MobilePhone = mobilePhone != null ? mobilePhone : '12345678';
        ld.OwnerId = userInfo.getUserId();
        insert ld;
        return ld;
    }
    // Method to create Campaign__c
    public static Campaign__c createCampaign(String campaignName, String description, Date startDate, Date endDate) {
        Campaign__c campaign = new Campaign__c(
        //    Name = campaignName,
            Description__c = description,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Status__c = 'Planned' 
        );
        insert campaign;
        return campaign;
    }
    //Method for create Agency_Onboarding__c
    public static Agency_Onboarding__c createAgencyOnboardingRecord(String status, String email, String signatoryEmail) {
        // Retrieve the Record Type ID for 'Agency_Registration'
        Id recordTypeId = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Agency_Registration')
            .getRecordTypeId();

        // Create the Agency_Onboarding__c record with provided or default values
        Agency_Onboarding__c onboardingRecord = new Agency_Onboarding__c(
            Status__c = status != null ? status : 'Pending', // Default to 'Pending' if null
            Email__c = email != null ? email : 'test2@example.com',
            Signatory_Email__c = signatoryEmail != null ? signatoryEmail : 'signatory2@example.com',
            RecordTypeId = recordTypeId
        );

        // Insert the record and return it
        insert onboardingRecord;
        return onboardingRecord;
    }
    
     public static User createTestUser(String alias) {
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            Alias = alias,
            Email = alias + '@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = alias,
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = alias + '@test.com.salesforce.com',
            ProfileId = profile.Id
        );
        insert testUser;
        return testUser;
    }
    
    public static Customer_Unit_Other_Charges__c createAdditionalCharges(Sales_Booking__c salesBooking, Customer_Unit__c customerUnit, Boolean otherCharge) {
        Customer_Unit_Other_Charges__c additionalCharges = new Customer_Unit_Other_Charges__c(
            Sales_Booking__c = salesBooking.Id,
            Customer_Unit__c = customerUnit.Id,
           // Other_Charge__c = otherCharge,
            Charges_Name__c = 'Knowledge Fees'
        );
        insert additionalCharges;
        return additionalCharges;
    }

    public static Additional_Charge_Line_Item__c createAdditionalChargeLineItem(Customer_Unit_Other_Charges__c additionalCharges, Decimal amount, Date paymentDate) {
        Additional_Charge_Line_Item__c chargeLineItem = new Additional_Charge_Line_Item__c(
            Additional_Charges__c = additionalCharges.Id,
            Amount__c = amount,
            Payment_Date__c = paymentDate,
            Invoice_Generated__c = false
        );
        insert chargeLineItem;
        return chargeLineItem;
    }

    public static Transaction_Type__c createTransactionType(Boolean IsInsert, Project__c project, String usageType, String memoLineName, Decimal vatRate) {
        Transaction_Type__c transactionType = new Transaction_Type__c(
            Project__c = project.Id,
            Usage_Type__c = usageType,
            Memo_Line_Name__c = memoLineName,
            VAT_Rate__c = vatRate
        );
        if(IsInsert){
            insert transactionType;
        }
        return transactionType;
    }
    
      public static List<Other_Charges__c> createOtherCharges(Integer recordCount, Id projectId, Boolean defaultFlag) {
    List<Other_Charges__c> otherChargesList = new List<Other_Charges__c>();
    
    for (Integer i = 0; i < recordCount; i++) {
        Other_Charges__c otherCharge = new Other_Charges__c(
            Project__c = projectId,
            Default_Flag__c = defaultFlag,
            Discount__c = 10.0, 
            Price_Number__c = 1000.0, 
            Rate__c = 5.0
        );
        otherChargesList.add(otherCharge);
    }
    
    if (!otherChargesList.isEmpty()) {
        insert otherChargesList;
    }
    
    return otherChargesList;
}
   
    public static List<Payment_Milestones__c> createPaymentMilestones(Integer noOfRecords, Boolean isInsert) {
        List<Payment_Milestones__c> paymentMilestonesList = new List<Payment_Milestones__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Payment_Milestones__c milestone = new Payment_Milestones__c();
            milestone.Active__c = true;
            milestone.Months__c = i + 1;
            milestone.Milestone_Event__c = 'Milestone ' + (i + 1);
            milestone.Milestone_Event_Arabic__c = 'حدث ' + (i + 1);
            milestone.Event_Type__c = 'Months';
            milestone.Days__c = (i + 1) * 30;
            paymentMilestonesList.add(milestone);
        }
        if (isInsert) {
            insert paymentMilestonesList;
        }
        return paymentMilestonesList;
    }
    public static Task createTask(Boolean insertRecord,String sbj,String status, Id whatid, String Task_Type, String recordTypeId) {
        Task testTask = new Task(
            Subject = sbj,
            Status = status,
            WhatId = whatid,
            Task_Type__c = Task_Type,
            RecordTypeId =recordTypeId
        );
        
        if (insertRecord) {
            insert testTask;
        }
        
        return testTask;
    }
    
    
}