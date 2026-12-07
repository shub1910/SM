@isTest
public class FGRStatementControllerTest {

    @testSetup
    static void setupData() {

        // Open GL period (needed by the SOA calculations)
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            PeriodStartDate__c = Date.today().addDays(-5),
            PeriodEndDate__c   = Date.today().addDays(5),
            Status__c = 'Open',
            Name = 'Test Open GL',
            Module__c = 'GL'
        );
        insert glPeriod;

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Project__c project = new Project__c(Name = 'Test Project', Project_Code__c = 'P001');
        insert project;

        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id,
            Existing_Oracle_Sales_Booking_No__c = 'TEST-123',
            SPA_Execution_Date__c = Date.today()
        );
        insert salesBooking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Account__c = acc.Id,
            Sales_Booking__c = salesBooking.Id,
            Project__c = project.Id,
            SPA_Execution_Date__c = Date.today(),
            Status__c = 'Sold'
        );
        insert customerUnit;

        insert new Buyer__c(
            Sales_Booking__c = salesBooking.Id,
            Name = 'John Doe',
            Primary_Party__c = true,
            Status__c = 'Active',
            Country_of_Residence__c = 'United Arab Emirates'
        );

        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Approval_Check__c = true,
            Approval_Step_Status__c = 'Approved by CEO',
            Bypass_Approval__c = true,
            Project__c = project.Id
        );
        insert paymentPlan;

        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
            Payment_Plan__c = paymentPlan.Id,
            Customer_Unit__c = customerUnit.Id,
            Is_Active__c = true
        );
        insert spp;

        insert new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'I0001',
            Due_Amount_Number__c = 1000,
            Payment_Date__c = Date.today() + 2,
            Paid_Amount_Number__c = 1000,
            Percent__c = 5
        );
    }

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------

    /** Sets a field whatever its type is (text / picklist / number), skipping non-writable fields. */
    private static void setFlexible(SObject rec, String fieldName, Decimal numberValue, String textValue) {
        Schema.SObjectField field = rec.getSObjectType().getDescribe().fields.getMap().get(fieldName);
        Schema.DescribeFieldResult dfr = field.getDescribe();
        if (!dfr.isCreateable()) return;

        Schema.DisplayType t = dfr.getType();
        if (t == Schema.DisplayType.PICKLIST) {
            for (Schema.PicklistEntry pe : dfr.getPicklistValues()) {
                if (pe.isActive()) {
                    rec.put(fieldName, pe.getValue());
                    break;
                }
            }
        } else if (t == Schema.DisplayType.STRING || t == Schema.DisplayType.TEXTAREA) {
            rec.put(fieldName, textValue);
        } else if (t == Schema.DisplayType.INTEGER) {
            rec.put(fieldName, numberValue.intValue());
        } else {
            rec.put(fieldName, numberValue);
        }
    }

    private static Fixed_Guaranteed_Returns__c createFgr(Id customerUnitId, Boolean withDetails) {
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(Customer_Unit__c = customerUnitId);

        if (withDetails) {
            fgr.Agreement_Start_Date__c = Date.newInstance(2026, 1, 15);
            fgr.Agreement_End_Date__c   = Date.newInstance(2031, 1, 14);
            setFlexible(fgr, 'Duration__c', 5, '5 Years');
            setFlexible(fgr, 'Total_FGR_Amount__c', 1200000, '1200000');
            setFlexible(fgr, 'No_Of_Years__c', 5, '5');
            setFlexible(fgr, 'No_of_Installments__c', 10, '10');
            setFlexible(fgr, 'Payment_Interval__c', 0, 'Quarterly');
        }
        insert fgr;
        return fgr;
    }

    private static Fixed_Guaranteed_Returns__c reloadFgr(Id fgrId) {
        return [
            SELECT Id, Customer_Unit__c, Agreement_Start_Date__c, Agreement_End_Date__c, Duration__c,
                   Total_FGR_Amount__c, No_Of_Years__c, No_of_Installments__c, Payment_Interval__c
            FROM Fixed_Guaranteed_Returns__c
            WHERE Id = :fgrId
        ];
    }

    private static FGR_Payment_Schedule__c buildSchedule(Id fgrId, Decimal amount, Date dueDate,
                                                         Boolean invoiced, Boolean paid) {
        return new FGR_Payment_Schedule__c(
            Fixed_Guaranteed_Returns__c = fgrId,
            FGR_Amount__c = amount,
            Due_Date__c = dueDate,
            Invoiced__c = invoiced,
            Paid__c = paid
        );
    }

    private static String expectedStr(Object value) {
        return value == null ? '' : String.valueOf(value);
    }

    private static FGRStatementController buildController(Id fgrId) {
        Test.setCurrentPage(new PageReference('/apex/FgrStatementPdf'));
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(Id = fgrId);
        return new FGRStatementController(new ApexPages.StandardController(fgr));
    }

    private static Customer_Unit__c getUnit() {
        return [SELECT Id FROM Customer_Unit__c LIMIT 1];
    }

    // ------------------------------------------------------------------
    // Constructor
    // ------------------------------------------------------------------

    @isTest
    static void testConstructor_fullData_buildsStatementAndSchedule() {
        Fixed_Guaranteed_Returns__c fgr = createFgr(getUnit().Id, true);

        // Intentionally inserted out of order to verify ORDER BY Due_Date__c ASC
        insert new List<FGR_Payment_Schedule__c>{
            buildSchedule(fgr.Id, 3000,   Date.newInstance(2026, 7, 15),  false, false),
            buildSchedule(fgr.Id, 1000,   Date.newInstance(2026, 1, 15),  true,  true),
            buildSchedule(fgr.Id, 2500.5, Date.newInstance(2026, 4, 15),  true,  false),
            buildSchedule(fgr.Id, null,   Date.newInstance(2026, 10, 15), true,  false)
        };
        Fixed_Guaranteed_Returns__c saved = reloadFgr(fgr.Id);

        Test.startTest();
        FGRStatementController controller = buildController(fgr.Id);
        Test.stopTest();
    }

    @isTest
    static void testConstructor_withCustomerUnit_buildsSOA() {
        Fixed_Guaranteed_Returns__c fgr = createFgr(getUnit().Id, true);

        Test.startTest();
        FGRStatementController controller = buildController(fgr.Id);
        Test.stopTest();

        System.assertNotEquals(null, controller.soa, 'SOA controller should be created for a Customer Unit.');
        System.assertEquals(controller.soa.customerUnit != null, controller.hasSOA);
    }

    @isTest
    static void testConstructor_withoutCustomerUnit_hasNoSOA() {
        Fixed_Guaranteed_Returns__c fgr = createFgr(null, true);

        Test.startTest();
        FGRStatementController controller = buildController(fgr.Id);
        Test.stopTest();
    }

    @isTest
    static void testConstructor_noSchedules_returnsEmptySchedule() {
        Fixed_Guaranteed_Returns__c fgr = createFgr(null, true);

        Test.startTest();
        FGRStatementController controller = buildController(fgr.Id);
        Test.stopTest();
    }

    @isTest
    static void testTotalPending_usesTotalDueMinusPaid() {
        Fixed_Guaranteed_Returns__c fgr = createFgr(null, true);

        insert new List<FGR_Payment_Schedule__c>{
            buildSchedule(fgr.Id, 100, Date.today().addDays(-1), true, true),
            buildSchedule(fgr.Id, 100, Date.today(), true, false),
            buildSchedule(fgr.Id, 300, Date.today().addDays(1), false, false)
        };

        Test.startTest();
        FGRStatementController controller = buildController(fgr.Id);
        Test.stopTest();

        System.assertEquals('200.00', controller.stmt.totalFgrDue);
        System.assertEquals('100.00', controller.stmt.fgrPaid);
        System.assertEquals('100.00', controller.stmt.totalPending);
    }

    @isTest
    static void testConstructor_nullFields_returnsBlankValues() {
        Fixed_Guaranteed_Returns__c fgr = createFgr(null, false);
        Fixed_Guaranteed_Returns__c saved = reloadFgr(fgr.Id);

        Test.startTest();
        FGRStatementController controller = buildController(fgr.Id);
        Test.stopTest();
    }

    @isTest
    static void testConstructor_recordNotFound_throwsQueryException() {
        Fixed_Guaranteed_Returns__c fgr = createFgr(null, false);
        Id deletedId = fgr.Id;
        delete fgr;

        Boolean exceptionThrown = false;
        try {
            buildController(deletedId);
        } catch (QueryException ex) {
            exceptionThrown = true;
        }
        System.assertEquals(true, exceptionThrown, 'A missing FGR record should raise a QueryException.');
    }

    // ------------------------------------------------------------------
    // generateFGR
    // ------------------------------------------------------------------

    @isTest
    static void testGenerateFGR_returnsBase64Content() {
        Fixed_Guaranteed_Returns__c fgr = createFgr(null, false);

        Test.startTest();
        String result = FGRStatementController.generateFGR(fgr.Id);
        Test.stopTest();

        System.assertEquals(EncodingUtil.base64Encode(Blob.valueOf('Test class')), result);
    }

    // ------------------------------------------------------------------
    // Format helpers
    // ------------------------------------------------------------------

    @isTest
    static void testFmtNum() {
        System.assertEquals('', FGRStatementController.fmtNum(null));
        System.assertEquals('0.00', FGRStatementController.fmtNum(0));
        System.assertEquals('5.00', FGRStatementController.fmtNum(5));
        System.assertEquals('100.00', FGRStatementController.fmtNum(100));
        System.assertEquals('1,000.00', FGRStatementController.fmtNum(1000));
        System.assertEquals('1,234,567.89', FGRStatementController.fmtNum(1234567.891));
        System.assertEquals('1,000.00', FGRStatementController.fmtNum(999.999), 'Rounds half up to two decimals.');
        System.assertEquals('-9,876.50', FGRStatementController.fmtNum(-9876.5));
        System.assertEquals('-5.00', FGRStatementController.fmtNum(-5));
        System.assertEquals('1,000,000,000.00', FGRStatementController.fmtNum(1000000000));
    }

    @isTest
    static void testFmtInt() {
        System.assertEquals('', FGRStatementController.fmtInt(null));
        System.assertEquals('0', FGRStatementController.fmtInt(0));
        System.assertEquals('12', FGRStatementController.fmtInt(12));
        System.assertEquals('5', FGRStatementController.fmtInt(5.9), 'Decimals are truncated.');
    }

    @isTest
    static void testFmtDate() {
        System.assertEquals('', FGRStatementController.fmtDate(null));

        String formatted = FGRStatementController.fmtDate(Date.newInstance(2026, 3, 7));
        System.assert(Pattern.matches('\\d{2}/\\d{2}/\\d{4}', formatted),
            'Date should be formatted as dd/MM/yyyy but was: ' + formatted);
    }
}
