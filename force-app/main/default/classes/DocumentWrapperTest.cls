@isTest
public class DocumentWrapperTest {
    @isTest
    static void testDocumentWrapper() {
        // Create an instance of DocumentWrapper and set values
        DocumentWrapper wrapper = new DocumentWrapper();
        wrapper.documentType = 'Contract';
        wrapper.documentNumber = '12345';
        wrapper.documentName = 'TestDoc.pdf';
        wrapper.blobFile = Blob.valueOf('Sample Blob Content');
        wrapper.sObjectName = 'Account';
        wrapper.sObjId = '001XXXXXXXXXXXXXXX';
        wrapper.documentID = 'a0XXXXXXXXXXXXXXX';
        wrapper.isUploaded = true;
        wrapper.documentIDURL = 'https://test.salesforce.com/document/12345';
        wrapper.recordId = '00QXXXXXXXXXXXXXXX';
        wrapper.hasUrl = true;
        wrapper.fileUrl = 'https://test.salesforce.com/files/12345';
        wrapper.leadId = '00QXXXXXXXXXXXXXXX';
        wrapper.fileType = 'pdf';
        wrapper.isSalesBookingDocuments = true;
        wrapper.UnitName = 'Test Unit';
        wrapper.UnitId = 'a1XXXXXXXXXXXXXXX';
        wrapper.contentVersionId = '068XXXXXXXXXXXXXXX';

        // Assertions to validate the values
        System.assertEquals('Contract', wrapper.documentType, 'Document Type should match');
        System.assertEquals('12345', wrapper.documentNumber, 'Document Number should match');
        System.assertEquals('TestDoc.pdf', wrapper.documentName, 'Document Name should match');
        System.assertEquals(Blob.valueOf('Sample Blob Content'), wrapper.blobFile, 'Blob content should match');
        System.assertEquals('Account', wrapper.sObjectName, 'SObject Name should match');
        System.assertEquals('001XXXXXXXXXXXXXXX', wrapper.sObjId, 'SObject ID should match');
        System.assertEquals('a0XXXXXXXXXXXXXXX', wrapper.documentID, 'Document ID should match');
        System.assertEquals(true, wrapper.isUploaded, 'isUploaded flag should be true');
        System.assertEquals('https://test.salesforce.com/document/12345', wrapper.documentIDURL, 'Document ID URL should match');
        System.assertEquals('00QXXXXXXXXXXXXXXX', wrapper.recordId, 'Record ID should match');
        System.assertEquals(true, wrapper.hasUrl, 'hasUrl flag should be true');
        System.assertEquals('https://test.salesforce.com/files/12345', wrapper.fileUrl, 'File URL should match');
        System.assertEquals('00QXXXXXXXXXXXXXXX', wrapper.leadId, 'Lead ID should match');
        System.assertEquals('pdf', wrapper.fileType, 'File Type should match');
        System.assertEquals(true, wrapper.isSalesBookingDocuments, 'isSalesBookingDocuments flag should be true');
        System.assertEquals('Test Unit', wrapper.UnitName, 'Unit Name should match');
        System.assertEquals('a1XXXXXXXXXXXXXXX', wrapper.UnitId, 'Unit ID should match');
        System.assertEquals('068XXXXXXXXXXXXXXX', wrapper.contentVersionId, 'Content Version ID should match');
    }
}