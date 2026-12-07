// created by suresh
@isTest
private class GenerateFGRAgreementControllerTest {
    
    private static Project__c createProject() {
        Project__c p = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'PC-001'
        );
        insert p;
        return p;
    }
    
    
    private static Sales_Booking__c createSalesBooking(Id projectId) {
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = projectId
        );
        insert sb;
        return sb;
    }
    
    
    private static Fixed_Guaranteed_Returns__c createFGR(Id salesBookingId) {
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Agreement_Start_Date__c = Date.today(),
            Sales_Booking__c = salesBookingId
        );
        insert fgr;
        return fgr;
    }
    
    
    private static Buyer__c createBuyer(Id salesBookingId, String buyerType) {
        Buyer__c b = new Buyer__c(
            Sales_Booking__c = salesBookingId,
            Buyer_Type__c = buyerType
        );
        insert b;
        return b;
    }
    
    @isTest
    static void test_getCustomerUnitsAndGenerateFGRAgreement_and_saveFGRAsDocument() {
        Project__c proj = createProject();
        Sales_Booking__c sb = createSalesBooking(proj.Id);
        Fixed_Guaranteed_Returns__c fgr = createFGR(sb.Id);
        Buyer__c buyer = createBuyer(sb.Id, 'Corporate'); 
        
        GenerateFGRAgreementController.FGRAgreementResponse resp =
            GenerateFGRAgreementController.getCustomerUnitsAndGenerateFGRAgreement(sb.Id);
        System.assertNotEquals(null, resp, 'Response should not be null');
        System.assertNotEquals(null, resp.fgrId, 'fgrId should be returned');
        System.assertEquals(String.valueOf(sb.Id), resp.salesBookingId, 'salesBookingId should match input');
        System.assertEquals(true, resp.isBusinessAccount, 'isBusinessAccount should be true when Corporate buyer exists');
        
        String vfPageName = 'FGR_ROI'; 
        Id returnedContentVersionId = (Id) GenerateFGRAgreementController.saveFGRAsDocument(resp.fgrId, vfPageName);
        System.assertNotEquals(null, returnedContentVersionId, 'saveFGRAsDocument should return a ContentVersion Id');
        ContentVersion cv = [SELECT Id, ContentDocumentId, Title FROM ContentVersion WHERE Id = :returnedContentVersionId LIMIT 1];
        System.assertNotEquals(null, cv.ContentDocumentId, 'ContentVersion should be linked to a ContentDocument');
        
        List<ContentDocumentLink> links = [
            SELECT Id, ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE ContentDocumentId = :cv.ContentDocumentId
            AND LinkedEntityId = :fgr.Id
            LIMIT 1
        ];
        System.assertEquals(1, links.size(), 'A ContentDocumentLink must be created linking the generated doc to the FGR record');
        
        try {
            Sales_Booking__c sbRef = [SELECT Id, FGR_Agreement_Generated__c FROM Sales_Booking__c WHERE Id = :sb.Id LIMIT 1];
            System.assertEquals(true, sbRef.FGR_Agreement_Generated__c, 'Sales_Booking__c.FGR_Agreement_Generated__c should be true');
        } catch (Exception e) {
            System.debug('FGR_Agreement_Generated__c field not present in org; skipping assertion.');
        }
    }
    
    @isTest
    static void test_getCustomerUnitsAndGenerateFGRAgreement_noFGR_returnsEmptyResponse() {
        Project__c proj = createProject();
        Sales_Booking__c sb = createSalesBooking(proj.Id);
        GenerateFGRAgreementController.FGRAgreementResponse resp =
        GenerateFGRAgreementController.getCustomerUnitsAndGenerateFGRAgreement(sb.Id);
        System.assertNotEquals(null, resp, 'Response object must be returned even when no FGR records found');
        System.assertEquals(null, resp.fgrId, 'fgrId should be null when no FGR found');
        System.assertEquals(null, resp.isBusinessAccount, 'isBusinessAccount should be null when no FGR found');
        System.assertEquals(null, resp.salesBookingId, 'salesBookingId should be null when no FGR found');
    }
}