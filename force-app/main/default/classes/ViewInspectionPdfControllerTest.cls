/*******************************************************************************************
 * Class Name: ViewInspectionPdfControllerTest
 * Description: This is a test class for the ViewInspectionPdfController class
 ******************************************************************************************/
@isTest
public class ViewInspectionPdfControllerTest {
    @isTest
    static void testGetFpId(){
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;
        Customer_Unit__c customerUnit = new Customer_Unit__c();
        customerUnit.Name = 'Unit-001';
        customerUnit.Sales_Booking__c = salesBooking.Id;
        insert customerUnit;

        Case caseRecord = new Case();
        caseRecord.Existing_Customer_Unit__c = customerUnit.Id;
        caseRecord.Status = 'Pending for Finance';
        insert caseRecord;

        //create snag record
        SNAGs__c snag = new SNAGs__c(
            Customer_Unit__c = customerUnit.Id,
            Case__c = caseRecord.Id,
            FPId__c = 123
        );
        insert snag;

        Test.startTest();
        Decimal result = ViewInspectionPdfController.getFpId(caseRecord.Id);
        Test.stopTest();

        //assert the result
        Assert.areEqual(123, result, 'FPID should be equal');
    }
}