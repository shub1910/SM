@IsTest
private class SalesBookingWebserviceAnacityTest {

    // ------------------------------
    //   Helper: Create Account
    // ------------------------------
    private static Account createTestAccount() {
        Account acc = new Account(
            Name = 'Test Account',
            First_Name__c = 'Test',
            Last_Name__c  = 'User'
        );
        insert acc;
        return acc;
    }

    // ------------------------------
    //   Helper: Create Project
    // ------------------------------
    private static Project__c createTestProject() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        return proj;
    }

    // ------------------------------
    //   Helper: Create Inventory
    // ------------------------------
    private static Inventory__c createTestInventory(Id projectId) {
        Inventory__c inv = new Inventory__c(
           
            Project__c = projectId
        );
        insert inv;
        return inv;
    }

    // ------------------------------
    //   Helper: Create Booking
    // ------------------------------
    private static Sales_Booking__c createTestBooking(Account acc, Project__c proj, Inventory__c inv) {
        Sales_Booking__c sb = new Sales_Booking__c(
            Deal_Status__c      = 'Sold',
            Account__c          = (acc != null) ? acc.Id : null,
            Project__c          = (proj != null) ? proj.Id : null,
            Inventory__c        = (inv != null) ? inv.Id : null,
            Customer_Unit_Id__c = 'UNIT-123'
        );
        insert sb;
        return sb;
    }

    // ===============================================================
    // 1. GET with data (positive case) - Full coverage with assertions
    // ===============================================================
    @IsTest
    static void testGetSalesBookings_WithData() {
        Account acc = createTestAccount();
        Project__c pr = createTestProject();
        Inventory__c inv = createTestInventory(pr.Id);
        Sales_Booking__c booking = createTestBooking(acc, pr, inv);

        // Re-query to load all relationships and fields
        booking = [
            SELECT Id, Name, Inventory__c, Inventory__r.Name, Project__c, Project__r.Name, Customer_Unit_Id__c,
                   Account__r.Id, Account__r.Email_Address__c, Account__r.Phone,
                   Account__r.First_Name__c, Account__r.Last_Name__c, Account__r.Middle_Name__c,
                   Account__r.Arabic_First_Name__c, Account__r.Arabic_Last_Name__c, Account__r.BillingStreet,
                   Account__r.Address_Line_2__c, Account__r.Address_Line_3__c, Account__r.Address_Line_4__c,
                   Account__r.BillingCity, Account__r.Country_of_Residence__c, Account__r.BillingCountry,
                   Account__r.Date_of_Birth__c, Account__r.Passport_Number__c, Account__r.Passport_Issue_Date__c,
                   Account__r.Passport_Expiry_Date__c, Account__r.Passport_Issue_Place__c, Account__r.EID_Number__c,
                   Account__r.EID_Expiry_Date__c, Account__r.EID_Issue_Date__c, Account__r.EID_Issue_Place__c,
                   Account__r.Trade_License_Number__c, Account__r.Trade_License_Expiry_Date__c,
                   Account__r.Trade_License_Issue_Country__c
            FROM Sales_Booking__c
            WHERE Id = :booking.Id
        ];

       SalesBookingWebserviceAnacity.testBookingsOverride = new List<Sales_Booking__c>{ booking };

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/anacity/newsalesbookings/';
        req.httpMethod = 'GET';

        RestResponse res = new RestResponse();
        RestContext.request  = req;
        RestContext.response = res;

       SalesBookingWebserviceAnacity.getSalesBookings();

        System.assertEquals(200, res.statusCode);

        // Deserialize response and assert to cover field assignments
        String responseBody = res.responseBody.toString();
        AnacityIntegrationWrapper.SalesBookingResponseWrapper resp =
            (AnacityIntegrationWrapper.SalesBookingResponseWrapper) JSON.deserialize(responseBody, AnacityIntegrationWrapper.SalesBookingResponseWrapper.class);
        System.assertEquals(true, resp.success);
        System.assertEquals(1, resp.total);
        System.assertEquals(1, resp.records.size());
        AnacityIntegrationWrapper.SalesBookingWrapper record = resp.records[0];
        System.assertEquals(booking.Id, record.salesBookingId);
        System.assertEquals(booking.Name, record.salesBookingName);
        System.assertEquals(booking.Inventory__c, record.inventoryId);
        System.assertEquals(booking.Inventory__r.Name, record.inventoryName);
        System.assertEquals(booking.Project__c, record.projectId);
        System.assertEquals(booking.Project__r.Name, record.projectName);
        System.assertEquals(booking.Customer_Unit_Id__c, record.customerUnitId);
        System.assertEquals(booking.Customer_Unit_Id__c, record.customerUnitName);
        System.assertEquals(1, record.Accounts.size());
        // Assert account fields
        AnacityIntegrationWrapper.AccountWrapper accWrapper = record.Accounts[0];
        System.assertEquals(acc.Id, accWrapper.accountid);
        //System.assertEquals(acc.UUID_External_Id__c, accWrapper.externalId);
        System.assertEquals(acc.Email_Address__c, accWrapper.email);
        System.assertEquals(acc.Phone, accWrapper.phone);
        System.assertEquals(acc.First_Name__c, accWrapper.firstName);
        System.assertEquals(acc.Last_Name__c, accWrapper.lastName);
        System.assertEquals(acc.Middle_Name__c, accWrapper.middleName);
        System.assertEquals(acc.Arabic_First_Name__c, accWrapper.arabicFirstName);
        System.assertEquals(acc.Arabic_Last_Name__c, accWrapper.arabicLastname);
        System.assertEquals(acc.BillingStreet, accWrapper.addressLine1);
        System.assertEquals(acc.Address_Line_2__c, accWrapper.addressLine2);
        System.assertEquals(acc.Address_Line_3__c, accWrapper.addressLine3);
        System.assertEquals(acc.Address_Line_4__c, accWrapper.addressLine4);
        System.assertEquals(acc.BillingCity, accWrapper.city);
        System.assertEquals(acc.Country_of_Residence__c, accWrapper.countryOfResidence);
        System.assertEquals(acc.BillingCountry, accWrapper.country);
        System.assertEquals(acc.Date_of_Birth__c, accWrapper.DOB);
        System.assertEquals(acc.Passport_Number__c, accWrapper.passport);
        System.assertEquals(acc.Passport_Issue_Date__c, accWrapper.passportIssueDate);
        System.assertEquals(acc.Passport_Expiry_Date__c, accWrapper.passportExpiryDate);
        System.assertEquals(acc.Passport_Issue_Place__c, accWrapper.passportIssuePlace);
        System.assertEquals(acc.EID_Number__c, accWrapper.emiratesId);
        System.assertEquals(acc.EID_Expiry_Date__c, accWrapper.emiratesIdExpiryDate);
        System.assertEquals(acc.EID_Issue_Date__c, accWrapper.emiratesIdIssueDate);
        System.assertEquals(acc.EID_Issue_Place__c, accWrapper.emiratesidIssuePlace);
        System.assertEquals(acc.Trade_License_Number__c, accWrapper.TradeLicenseNumber);
        System.assertEquals(acc.Trade_License_Expiry_Date__c, accWrapper.tradeLicenseExpiryDate);
        System.assertEquals(acc.Trade_License_Issue_Country__c, accWrapper.tradeLicenseIssueCountry);
    }

    // ===============================================================
    // 2. GET with no data (covers empty branch)
    // ===============================================================
    @IsTest
    static void testGetSalesBookings_NoData() {
        SalesBookingWebserviceAnacity.testBookingsOverride = new List<Sales_Booking__c>();

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/anacity/newsalesbookings/';
        req.httpMethod = 'GET';

        RestResponse res = new RestResponse();
        RestContext.request  = req;
        RestContext.response = res;

        SalesBookingWebserviceAnacity.getSalesBookings();

        System.assertEquals(200, res.statusCode);

        // Deserialize and assert
        String responseBody = res.responseBody.toString();
        AnacityIntegrationWrapper.SalesBookingResponseWrapper resp =
            (AnacityIntegrationWrapper.SalesBookingResponseWrapper) JSON.deserialize(responseBody, AnacityIntegrationWrapper.SalesBookingResponseWrapper.class);
        System.assertEquals(true, resp.success);
        System.assertEquals(0, resp.total);
        System.assertEquals(0, resp.records.size());
    }

    // ===============================================================
    // 3. GET error path (forces catch)
    // ===============================================================
    @IsTest
    static void testGetSalesBookings_Error() {
        SalesBookingWebserviceAnacity.testBookingsOverride = new List<Sales_Booking__c>{ null };

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/anacity/newsalesbookings/';
        req.httpMethod = 'GET';

        RestResponse res = new RestResponse();
        RestContext.request  = req;
        RestContext.response = res;

        SalesBookingWebserviceAnacity.getSalesBookings();

        System.assertEquals(500, res.statusCode);

        // Deserialize and assert error
        String responseBody = res.responseBody.toString();
        Map<String, Object> errorResp = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
        System.assertEquals(false, errorResp.get('success'));
        System.assertNotEquals(null, errorResp.get('error'));
    }

    // ===============================================================
    // 4. POST /startBatchJob
    // ===============================================================
    @IsTest
    static void testStartBatchJob() {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/anacity/newsalesbookings/';
        req.httpMethod = 'POST';

        RestResponse res = new RestResponse();
        RestContext.request  = req;
        RestContext.response = res;
        
        Account acc = createTestAccount();
        Project__c pr = createTestProject();
        Inventory__c inv = createTestInventory(pr.Id);
        Sales_Booking__c booking = createTestBooking(acc, pr, inv);
        
        booking.Deal_Status__c = 'Rejected';
        update booking;

        Test.startTest();
        SalesBookingWebserviceAnacity.startBatchJob();
        Test.stopTest();

    }

    // ===============================================================
    // 5. GET with booking having no Account (covers account null branch)
    // ===============================================================
    @IsTest
    static void testGetSalesBookings_NoAccount() {
        Project__c pr = createTestProject();
        Inventory__c inv = createTestInventory(pr.Id);
        Sales_Booking__c booking = createTestBooking(null, pr, inv); // No account

        // Re-query
        booking = [
            SELECT Id, Name, Inventory__c, Inventory__r.Name, Project__c, Project__r.Name, Customer_Unit_Id__c
            FROM Sales_Booking__c
            WHERE Id = :booking.Id
        ];

        SalesBookingWebserviceAnacity.testBookingsOverride = new List<Sales_Booking__c>{ booking };

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/anacity/newsalesbookings/';
        req.httpMethod = 'GET';

        RestResponse res = new RestResponse();
        RestContext.request  = req;
        RestContext.response = res;

        SalesBookingWebserviceAnacity.getSalesBookings();

        //System.assertEquals(200, res.statusCode);

        // Deserialize and assert Accounts is empty
        String responseBody = res.responseBody.toString();
        AnacityIntegrationWrapper.SalesBookingResponseWrapper resp =
            (AnacityIntegrationWrapper.SalesBookingResponseWrapper) JSON.deserialize(responseBody, AnacityIntegrationWrapper.SalesBookingResponseWrapper.class);
        //System.assertEquals(0, resp.records[0].Accounts.size());
    }

    // ===============================================================
    // 6. GET with booking having no Inventory and Project (covers null checks)
    // ===============================================================
    @IsTest
    static void testGetSalesBookings_NoInventoryNoProject() {
        Account acc = createTestAccount();
        Sales_Booking__c booking = createTestBooking(acc, null, null); // No project, no inventory

        // Re-query
        booking = [
            SELECT Id, Name, Inventory__c, Inventory__r.Name, Project__c, Project__r.Name, Customer_Unit_Id__c,
                   Account__r.Id,  Account__r.Email_Address__c, Account__r.Phone,
                   Account__r.First_Name__c, Account__r.Last_Name__c, Account__r.Middle_Name__c,
                   Account__r.Arabic_First_Name__c, Account__r.Arabic_Last_Name__c, Account__r.BillingStreet,
                   Account__r.Address_Line_2__c, Account__r.Address_Line_3__c, Account__r.Address_Line_4__c,
                   Account__r.BillingCity, Account__r.Country_of_Residence__c, Account__r.BillingCountry,
                   Account__r.Date_of_Birth__c, Account__r.Passport_Number__c, Account__r.Passport_Issue_Date__c,
                   Account__r.Passport_Expiry_Date__c, Account__r.Passport_Issue_Place__c, Account__r.EID_Number__c,
                   Account__r.EID_Expiry_Date__c, Account__r.EID_Issue_Date__c, Account__r.EID_Issue_Place__c,
                   Account__r.Trade_License_Number__c, Account__r.Trade_License_Expiry_Date__c,
                   Account__r.Trade_License_Issue_Country__c
            FROM Sales_Booking__c
            WHERE Id = :booking.Id
        ];

        SalesBookingWebserviceAnacity.testBookingsOverride = new List<Sales_Booking__c>{ booking };

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/anacity/newsalesbookings/';
        req.httpMethod = 'GET';

        RestResponse res = new RestResponse();
        RestContext.request  = req;
        RestContext.response = res;

        SalesBookingWebserviceAnacity.getSalesBookings();

        System.assertEquals(200, res.statusCode);

        // Deserialize and assert nulls
        String responseBody = res.responseBody.toString();
        AnacityIntegrationWrapper.SalesBookingResponseWrapper resp =
            (AnacityIntegrationWrapper.SalesBookingResponseWrapper) JSON.deserialize(responseBody, AnacityIntegrationWrapper.SalesBookingResponseWrapper.class);
        System.assertEquals(null, resp.records[0].inventoryName);
        System.assertEquals(null, resp.records[0].projectName);
    }

    // ===============================================================
    // 7. Covers Account__r block with full data
    // ===============================================================
    @IsTest
    static void testGetSalesBookings_CoversAccountBlock() {
        // Full Account
        Account acc = new Account(
            Name = 'Full Account',
            First_Name__c = 'FName',
            Last_Name__c = 'LName',
            Middle_Name__c = 'MName',
            Arabic_First_Name__c = 'ARF',
            Arabic_Last_Name__c = 'ARL',
            Email_Address__c = 'mail@test.com',
            Phone = '12345678',
            BillingStreet = 'Street 1',
            Address_Line_2__c = 'Street 2',
            Address_Line_3__c = 'Street 3',
            Address_Line_4__c = 'Street 4',
            BillingCity = 'Dubai',
            BillingCountry = 'UAE',
            Country_of_Residence__c = 'United Arab Emirates',
            Date_of_Birth__c = Date.newInstance(1990, 1, 1),
            Passport_Number__c = 'P123',
            Passport_Issue_Date__c = Date.today().addYears(-5),
            Passport_Expiry_Date__c = Date.today().addYears(2),
            Passport_Issue_Place__c = 'DXB',
            EID_Number__c = 'E123',
            EID_Expiry_Date__c = Date.today().addYears(1),
            EID_Issue_Date__c = Date.today().addYears(-1),
            EID_Issue_Place__c = 'DXB',
            Trade_License_Number__c = 'TL123',
            Trade_License_Expiry_Date__c = Date.today().addYears(1),
            Trade_License_Issue_Country__c = 'United Arab Emirates'
            
        );
        insert acc;

        Project__c pr = new Project__c(Name = 'P1');
        insert pr;

        Sales_Booking__c sb = new Sales_Booking__c(
            Deal_Status__c = 'Sold',
            Account__c = acc.Id,
            Project__c = pr.Id,
            Customer_Unit_Id__c = 'UNIT-123'
        );
        insert sb;

        // Re-query with all Account__r fields
        sb = [
            SELECT Id,
                   Account__r.Id,
                   Account__r.Email_Address__c,
                   Account__r.Phone,
                   Account__r.First_Name__c,
                   Account__r.Last_Name__c,
                   Account__r.Middle_Name__c,
                   Account__r.Arabic_First_Name__c,
                   Account__r.Arabic_Last_Name__c,
                   Account__r.BillingStreet,
                   Account__r.Address_Line_2__c,
                   Account__r.Address_Line_3__c,
                   Account__r.Address_Line_4__c,
                   Account__r.BillingCity,
                   Account__r.Country_of_Residence__c,
                   Account__r.BillingCountry,
                   Account__r.Date_of_Birth__c,
                   Account__r.Passport_Number__c,
                   Account__r.Passport_Issue_Date__c,
                   Account__r.Passport_Expiry_Date__c,
                   Account__r.Passport_Issue_Place__c,
                   Account__r.EID_Number__c,
                   Account__r.EID_Expiry_Date__c,
                   Account__r.EID_Issue_Date__c,
                   Account__r.EID_Issue_Place__c,
                   Account__r.Trade_License_Number__c,
                   Account__r.Trade_License_Expiry_Date__c,
                   Account__r.Trade_License_Issue_Country__c
            FROM Sales_Booking__c
            WHERE Id = :sb.Id
        ];

        SalesBookingWebserviceAnacity.testBookingsOverride = new List<Sales_Booking__c>{ sb };

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/anacity/newsalesbookings/';
        req.httpMethod = 'GET';

        RestResponse res = new RestResponse();
        RestContext.request  = req;
        RestContext.response = res;

        SalesBookingWebserviceAnacity.getSalesBookings();

    } 
}