@IsTest
public class SendInvoicePdfEmailInvocableTest {

    @testSetup
    static void setupData() {

        insert new GL_Period_Master__c(
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Datetime.now().addDays(-30),
            PeriodEndDate__c = Datetime.now().addDays(30)
        );

        Account acc = new Account(
            Name = 'Test Business Account',
            Email_Address__c = 'test@samanadev.com'
        );
        insert acc;

        Contact con = new Contact(
            LastName = 'Test',
            Email = 'test@samanadev.com',
            AccountId = acc.Id
        );
        insert con;
        
        Sales_Booking__c booking = new Sales_Booking__c(
            City__c = 'Dubai'
        );
        insert booking;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Account__c = acc.Id,
            Sales_Booking__c = booking.Id
        );
        insert cu;
        Account buyerAccount = new Account(
            Name = 'Buyer Account', Email_Address__c = 'buyer-account@example.com'
        );
        insert buyerAccount;
        Sales_Booking__c otherBooking = new Sales_Booking__c(City__c = 'Dubai');
        insert otherBooking;
        insert new List<Buyer__c>{
            new Buyer__c(Name = 'Buyer With Different Account Email', Sales_Booking__c = booking.Id,
                Status__c = 'Active', Account__c = buyerAccount.Id, Email__c = 'buyer-direct@example.com'),
            new Buyer__c(Name = 'Buyer Without Account', Sales_Booking__c = booking.Id,
                Status__c = 'Active', Email__c = 'buyer-second@example.com'),
            new Buyer__c(Name = 'Duplicate Email Buyer', Sales_Booking__c = booking.Id,
                Status__c = 'Active', Email__c = 'buyer-second@example.com'),
            new Buyer__c(Name = 'Blank Email Buyer', Sales_Booking__c = booking.Id,
                Status__c = 'Active'),
            new Buyer__c(Name = 'Inactive Buyer', Sales_Booking__c = booking.Id,
                Status__c = 'Inactive', Email__c = 'inactive@example.com'),
            new Buyer__c(Name = 'Other Booking Buyer', Sales_Booking__c = otherBooking.Id,
                Status__c = 'Active', Email__c = 'other-booking@example.com')
        };
       
     

        List<Invoice__c> invoices = new List<Invoice__c>();
        for (Integer i = 0; i < 3; i++) {
            invoices.add(new Invoice__c(
                Customer_Unit__c = cu.Id,
                Sales_Booking__c = booking.Id,
                Invoice_Category__c = 'Actual',
                Cancelled__c = false
            ));
        }
        insert invoices;
    }

    @IsTest
    static void testSendInvoicePdfs_success() {

        Customer_Unit__c cu = [SELECT Id, Name, Project_Name__c, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];

        List<Invoice__c> invoices = [SELECT Id FROM Invoice__c LIMIT 3];

        SendInvoicePdfEmailInvocable.FlowInput input = new SendInvoicePdfEmailInvocable.FlowInput();
        input.customerUnitId = cu.Id;
        input.invoiceIds = new List<Id>();

        for (Invoice__c r : invoices) {
            input.invoiceIds.add(r.Id);
        }

        Test.startTest();
        SendInvoicePdfEmailInvocable.sendInvoicePdfs(
            new List<SendInvoicePdfEmailInvocable.FlowInput>{ input }
        );
        Test.stopTest();

        // EmailMessage created
        List<EmailMessage> emails = [SELECT Id, Customer_Unit__c, RelatedToId, FromAddress, ToAddress, Subject, HtmlBody, Status FROM EmailMessage WHERE Customer_Unit__c = :cu.Id
        ];
        System.assertEquals(1, emails.size(), 'One common email history must be saved for all buyers.');
        Set<Id> emailIds = new Set<Id>();
        for (EmailMessage email : emails) {
            emailIds.add(email.Id);
            System.assertEquals(cu.Id, email.RelatedToId);
            System.assertEquals('3', email.Status);
            System.assertEquals(AppSetting__mdt.getInstance('Send_Invoice_From_Address').TextValue__c, email.FromAddress,
                'History must use the From Address from App Setting metadata.');
            List<String> recipients = email.ToAddress.split(';');
            System.assertEquals(2, recipients.size(), 'Duplicate, blank, inactive and other-booking addresses must be excluded.');
            Set<String> recipientAddresses = new Set<String>();
            for (String recipient : recipients) {
                recipientAddresses.add(recipient.trim());
            }
            System.assertEquals(new Set<String>{'buyer-direct@example.com', 'buyer-second@example.com'},
                recipientAddresses, 'Use Buyer emails, not Account emails.');
            String normalizedSubject = email.Subject.replaceAll('\\s*-\\s*', '-');
            System.assert(normalizedSubject.startsWith('Samana Tax Invoice-'), 'Unexpected subject: ' + email.Subject);
            System.assert(normalizedSubject.endsWith('-' + cu.Name), 'Subject must contain the unit name.');
            if (String.isNotBlank(cu.Project_Name__c)) {
                System.assert(email.Subject.contains(cu.Project_Name__c));
                System.assert(email.HtmlBody.contains(cu.Project_Name__c));
            }
            System.assert(email.HtmlBody.contains(cu.Name));
            System.assert(email.HtmlBody.contains('As requested, please find attached the Tax Invoice for '));
            System.assert(!email.HtmlBody.contains('{!'), 'Body must have no unresolved merge fields.');
            System.assert(!email.Subject.contains('{!'), 'Subject must have no unresolved merge fields.');
            System.assert(email.HtmlBody.contains('Dear Valued Client,'), 'Use the common greeting without a buyer name.');
            System.assert(!email.HtmlBody.contains('Buyer With Different Account Email'));
            System.assert(!email.HtmlBody.contains('Buyer Without Account'));
            System.assert(!email.HtmlBody.contains('Duplicate Email Buyer'));
        }

        // PDFs stored
        List<ContentVersion> cvs = [SELECT Id, ContentDocumentId, Title, VersionData FROM ContentVersion WHERE Title LIKE 'Invoice_%'];
        System.assertEquals(invoices.size(), cvs.size(), 'Each selected invoice PDF must be saved once.');
        Set<Id> documentIds = new Set<Id>();
        Set<String> expectedNames = new Set<String>();
        for (Invoice__c invoice : invoices) {
            expectedNames.add('Invoice_' + invoice.Id + '.pdf');
        }
        for (ContentVersion cv : cvs) {
            documentIds.add(cv.ContentDocumentId);
            System.assert(expectedNames.contains(cv.Title));
            System.assertEquals('TEST_PDF_CONTENT', cv.VersionData.toString());
        }

        // PDFs linked to EmailMessage
        List<ContentDocumentLink> links = [SELECT ContentDocumentId, LinkedEntityId, ShareType FROM ContentDocumentLink WHERE LinkedEntityId IN :emailIds];
        System.assertEquals(invoices.size(), links.size(), 'One file link per selected invoice on the common email history.');
        Map<Id, Set<Id>> documentsByEmail = new Map<Id, Set<Id>>();
        for (ContentDocumentLink link : links) {
            System.assertEquals('V', link.ShareType);
            if (!documentsByEmail.containsKey(link.LinkedEntityId)) {
                documentsByEmail.put(link.LinkedEntityId, new Set<Id>());
            }
            documentsByEmail.get(link.LinkedEntityId).add(link.ContentDocumentId);
        }
        for (Id emailId : emailIds) {
            System.assertEquals(documentIds, documentsByEmail.get(emailId),
                'The common email history must link to all selected invoice files.');
        }
    }

    @IsTest
    static void testCustomerAccountEmailNotRequired() {
        Customer_Unit__c cu = [SELECT Id, Account__c FROM Customer_Unit__c LIMIT 1];
        update new Account(Id = cu.Account__c, Email_Address__c = null);

        SendInvoicePdfEmailInvocable.FlowInput input = new SendInvoicePdfEmailInvocable.FlowInput();
        input.customerUnitId = cu.Id;
        input.invoiceIds = new List<Id>{[SELECT Id FROM Invoice__c WHERE Customer_Unit__c = :cu.Id LIMIT 1].Id};

        Test.startTest();
        SendInvoicePdfEmailInvocable.sendInvoicePdfs(new List<SendInvoicePdfEmailInvocable.FlowInput>{input});
        Test.stopTest();

        List<EmailMessage> emails = [SELECT ToAddress FROM EmailMessage WHERE Customer_Unit__c = :cu.Id];
        System.assertEquals(1, emails.size());
        Set<String> recipients = new Set<String>();
        for (EmailMessage email : emails) {
            System.assertEquals(2, email.ToAddress.split(';').size());
            for (String recipient : email.ToAddress.split(';')) {
                recipients.add(recipient.trim());
            }
        }
        System.assertEquals(new Set<String>{'buyer-direct@example.com', 'buyer-second@example.com'},
            recipients, 'Buyer emails must work even when the Customer Unit Account email is blank.');
    }

    @IsTest
    static void testActiveBuyersWithoutEmails() {
        Customer_Unit__c cu = createRecipientScenarioUnit();
        insert new Buyer__c(
            Name = 'Active Buyer Without Email',
            Sales_Booking__c = cu.Sales_Booking__c,
            Status__c = 'Active'
        );
        System.assertEquals(1, [SELECT COUNT() FROM Buyer__c
            WHERE Sales_Booking__c = :cu.Sales_Booking__c AND Status__c = 'Active' AND Email__c = null]);
        assertNoBuyerRecipients(cu.Id);
    }

    @IsTest
    static void testNoActiveBuyers() {
        // An Account email exists, but must not be used as a fallback recipient.
        Customer_Unit__c cu = createRecipientScenarioUnit();
        insert new Buyer__c(
            Name = 'Inactive Scenario Buyer',
            Sales_Booking__c = cu.Sales_Booking__c,
            Status__c = 'Inactive',
            Email__c = 'inactive-scenario@example.com'
        );
        System.assertEquals(0, [SELECT COUNT() FROM Buyer__c
            WHERE Sales_Booking__c = :cu.Sales_Booking__c AND Status__c = 'Active']);
        assertNoBuyerRecipients(cu.Id);
    }

    private static Customer_Unit__c createRecipientScenarioUnit() {
        Id accountId = [SELECT Account__c FROM Customer_Unit__c LIMIT 1].Account__c;
        Sales_Booking__c booking = new Sales_Booking__c(City__c = 'Dubai');
        insert booking;
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Recipient Scenario Unit',
            Account__c = accountId,
            Sales_Booking__c = booking.Id
        );
        insert cu;
        insert new Invoice__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = booking.Id,
            Invoice_Category__c = 'Actual',
            Cancelled__c = false
        );
        return cu;
    }

    private static void assertNoBuyerRecipients(Id customerUnitId) {
        SendInvoicePdfEmailInvocable.FlowInput input = new SendInvoicePdfEmailInvocable.FlowInput();
        input.customerUnitId = customerUnitId;
        input.invoiceIds = new List<Id>{[SELECT Id FROM Invoice__c
            WHERE Customer_Unit__c = :customerUnitId LIMIT 1].Id};
        Test.startTest();
        SendInvoicePdfEmailInvocable.sendInvoicePdfs(new List<SendInvoicePdfEmailInvocable.FlowInput>{input});
        Test.stopTest();
        System.assertEquals(0, [SELECT COUNT() FROM EmailMessage WHERE Customer_Unit__c = :customerUnitId]);
        System.assertEquals(0, [SELECT COUNT() FROM ContentVersion WHERE Title LIKE 'Invoice_%']);
    }

    @IsTest
    static void testEmptyInputs() {
        SendInvoicePdfEmailInvocable.sendInvoicePdfs(null);
        SendInvoicePdfEmailInvocable.sendInvoicePdfs(new List<SendInvoicePdfEmailInvocable.FlowInput>());
        System.assertEquals(0, [SELECT COUNT() FROM EmailMessage]);
    }

    @IsTest
    static void testNullInvoiceSelection() {
        SendInvoicePdfEmailInvocable.FlowInput input = new SendInvoicePdfEmailInvocable.FlowInput();
        Boolean rejected = false;
        Test.startTest();
        try {
            SendInvoicePdfEmailInvocable.sendInvoicePdfs(new List<SendInvoicePdfEmailInvocable.FlowInput>{input});
        } catch (AuraHandledException ex) {
            rejected = true;
        }
        Test.stopTest();
        System.assert(rejected, 'A null invoice selection must be rejected.');
        System.assertEquals(0, [SELECT COUNT() FROM EmailMessage]);
    }

    @IsTest
    static void testSelectionLimits() {
        SendInvoicePdfEmailInvocable.FlowInput input = new SendInvoicePdfEmailInvocable.FlowInput();
        for (Integer selectionCount : new List<Integer>{0, 6}) {
            input.invoiceIds = new List<Id>();
            Id invoiceId = [SELECT Id FROM Invoice__c LIMIT 1].Id;
            for (Integer i = 0; i < selectionCount; i++) {
                input.invoiceIds.add(invoiceId);
            }
            Boolean rejected = false;
            try {
                SendInvoicePdfEmailInvocable.sendInvoicePdfs(new List<SendInvoicePdfEmailInvocable.FlowInput>{input});
            } catch (AuraHandledException ex) {
                rejected = true;
            }
            System.assert(rejected, 'Selection count outside 1 to 5 must be rejected.');
        }
        System.assertEquals(0, [SELECT COUNT() FROM EmailMessage]);
    }
}
