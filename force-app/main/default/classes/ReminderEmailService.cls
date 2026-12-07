public class ReminderEmailService {
    
    public static void sendReminderEmails(List<Invoice__c> invoices) {
        
        
        if (invoices == null || invoices.isEmpty()) return;
        
        Date today = Date.today();
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        
        
        List<EmailMessage> emailMessagesToInsert = new List<EmailMessage>();
        
        
        Map<Id, List<Invoice__c>> unitInvoices = new Map<Id, List<Invoice__c>>();
        for (Invoice__c inv : invoices) {
            
            if (inv.Customer_Unit__c == null) continue;
            if (!unitInvoices.containsKey(inv.Customer_Unit__c)) {
                unitInvoices.put(inv.Customer_Unit__c, new List<Invoice__c>());
            }
            unitInvoices.get(inv.Customer_Unit__c).add(inv);
        }
        
        
        Map<Id, List<Receipt__c>> unitReceiptMap = new Map<Id, List<Receipt__c>>();
        Set<Id> unitIds = unitInvoices.keySet();
        if (!unitIds.isEmpty()) {
            for (Receipt__c r : [
                SELECT Id, Customer_Unit__c, Receipt_Amount_Project_Currency__c, Cheque_Date__c,
                Oracle_Receipt_Status__c, Receipt_Status__c, GL_Date__c
                FROM Receipt__c
                WHERE Customer_Unit__c = :unitIds
            ]) {
                if (!unitReceiptMap.containsKey(r.Customer_Unit__c)) {
                    unitReceiptMap.put(r.Customer_Unit__c, new List<Receipt__c>());
                }
                unitReceiptMap.get(r.Customer_Unit__c).add(r);
            }
        }
        
        
        Id orgWideEmailId = null;
        String orgWideFromAddress = null;
        try {
            OrgWideEmailAddress ow = [
                SELECT Id, Address
                FROM OrgWideEmailAddress
                WHERE DisplayName = 'Samana No Reply'
                LIMIT 1
            ];
            if (ow != null) {
                orgWideEmailId = ow.Id;
                orgWideFromAddress = ow.Address;
            }
        } catch (Exception e) {
            System.debug('OrgWideEmailAddress query failed (likely in test): ' + e.getMessage());
        }
        
        
        
        for (Id unitId : unitInvoices.keySet()) {
            List<Invoice__c> invList = unitInvoices.get(unitId);
            if (invList == null || invList.isEmpty()) continue; 
            
            Customer_Unit__c cu = invList[0].Customer_Unit__r;
            
            System.debug('cu------'+cu);
            
            if (cu == null || cu.Account__r == null || String.isBlank(cu.Account__r.Email_Address__c)) {
                continue;
            }
            
            
            List<Invoice__c> upcomingList = new List<Invoice__c>();
            List<Invoice__c> outstandingList = new List<Invoice__c>();
            List<Invoice__c> upComingOutstandingList = new List<Invoice__c>();
            
            for (Invoice__c inv : invList) {
                if ((inv.Due_Amount_Inclusive_VAT__c == null || inv.Due_Amount_Inclusive_VAT__c == 0) &&
                    (inv.BalanceToPay__c == null || inv.BalanceToPay__c == 0)) {
                        emailMessagesToInsert.add(createSkipEmailMessage(inv, cu, 'Skipped - Zero Amount', orgWideFromAddress));
                        continue;
                    }
                
                Integer diff = today.daysBetween(inv.Invoice_Due_Date__c);
                system.debug('diff--->'+diff);
                
                if(diff == 0 || diff == 7 || diff == 14){
                    if (cu.Balance_to_Pay_Installment__c != null && cu.Balance_to_Pay_Installment__c > 0){
                        Boolean hasBlockingReceipt = hasBlockingReceiptForUpcoming(
                            inv, unitReceiptMap.get(inv.Customer_Unit__c)
                        );
                        
                        if (!hasBlockingReceipt) {
                            upComingOutstandingList.add(inv);
                            continue;
                        } else {
                            System.debug('>>> Skipping invoice ' + inv.Name + ' due to valid receipt.');
                        }
                    }
                }
                
                if (diff == 0 || diff == 7 || diff == 14) {
                    Boolean hasBlockingReceipt = hasBlockingReceiptForUpcoming(
                        inv, unitReceiptMap.get(inv.Customer_Unit__c)
                    );
                    
                    if (!hasBlockingReceipt) {
                        upcomingList.add(inv);
                        continue;
                    } else {
                        System.debug('>>> Skipping invoice ' + inv.Name + ' due to valid receipt.');
                    }
                }
                
                else if (upcomingList.isEmpty() && (diff == -5 || diff == -20)) {
                    
                    if (inv.BalanceToPay__c != null && inv.BalanceToPay__c <= 1000) {
                        System.debug('Skipping outstanding invoice ' + inv.Name + ' because BalanceToPay <= 1000');
                        continue;
                    }
                    
                    Boolean hasBlockingReceipt = hasBlockingReceiptForUpcoming(
                        inv, unitReceiptMap.get(inv.Customer_Unit__c)
                    );
                    
                    if (!hasBlockingReceipt) {
                        outstandingList.add(inv);
                        continue;
                    } else {
                        System.debug('>>> Skipping invoice ' + inv.Name + ' due to valid receipt.');
                    }
                }
            }
            
            if (upcomingList.isEmpty() && outstandingList.isEmpty() && upComingOutstandingList.isEmpty()) {
                System.debug('Skipping unit ' + cu.Name + ' — no qualifying invoices.');
                continue;
            }
            
            
            String type = '';
            if (!upComingOutstandingList.isEmpty()) {
                type = 'UpcomingAndOutstanding';
            } else if (!upcomingList.isEmpty()) {
                type = 'Upcoming';
            } else if (!outstandingList.isEmpty()) {
                type = 'Outstanding';
            }
            
            
            Decimal overdueBalance = 0;
            Decimal overdueBalance1 = 0;
            if(type == 'Outstanding'){
                for (Invoice__c o : outstandingList) {
                    overdueBalance += (o.BalanceToPay__c != null ? o.BalanceToPay__c : 0);
                }
            }
            
            if (type == 'UpcomingAndOutstanding') {
                
                overdueBalance = cu.Balance_to_Pay_Installment__c != null ? cu.Balance_to_Pay_Installment__c : 0;
                
                if (overdueBalance <= 1000) {
                    type = 'Upcoming';
                    upcomingList.addAll(upComingOutstandingList);
                    upComingOutstandingList.clear();
                }
            }
            
            String subject;
            String body;
            
            if (type == 'UpcomingAndOutstanding') {
                subject = 'Upcoming & Outstanding Payment for Your Unit ' + cu.Name;
                body = buildUpcomingAndOutstandingBody(cu, upComingOutstandingList, overdueBalance, unitReceiptMap);
            } else if (type == 'Outstanding') {
                subject = 'Outstanding Payment for Your Unit ' + cu.Name;
                body = getOutstandingOnlyTemplate(outstandingList[0], overdueBalance, unitReceiptMap);
            } else {
                subject = 'Upcoming Payment for Your Unit ' + cu.Name;
                body = buildUpcomingListBody(cu, upcomingList, false, unitReceiptMap);
            }
            
            
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setToAddresses(new String[]{ cu.Account__r.Email_Address__c });
            email.setSubject(subject);
            email.setHtmlBody(
                '<html><body style="font-family:Arial,sans-serif;font-size:14px;color:#000;line-height:1.6;">' +
                '<div style="color:#000;">' + body + '</div></body></html>'
            );
            
            if (orgWideEmailId != null) {
                email.setOrgWideEmailAddressId(orgWideEmailId);
            }
            
            email.setSaveAsActivity(false);
            emails.add(email);
            
            
            
            
            System.debug('Queued email → ' + cu.Name + ' | ' + type + ' | ' + cu.Account__r.Email_Address__c);
            
            
            emailMessagesToInsert.add(createSentEmailMessage(null, cu, subject, body, type, orgWideFromAddress));
            
        }
        
        
        if (!emails.isEmpty()) {
            try {
                Messaging.sendEmail(emails);
                System.debug('Emails sent successfully: ' + emails.size());
            } catch (Exception e) {
                System.debug('Email send skipped in test: ' + e.getMessage());
            }
        } else {
            System.debug('No emails were sent.');
        }
        
        if (!emailMessagesToInsert.isEmpty()) {
            try {
                insert emailMessagesToInsert;
                System.debug('EmailMessage records inserted: ' + emailMessagesToInsert.size());
            } catch (DmlException dx) {
                System.debug('Failed to insert EmailMessage records: ' + dx.getMessage());
            }
        }
        
    }
    
    private static String formatAmount(Decimal amount) {
        if (amount == null) amount = 0;
        return amount.setScale(2).format();
    }
    
    
    
    private static EmailMessage createSkipEmailMessage(Invoice__c inv, Customer_Unit__c cu, String status, String fromAddress) {
        return createSkipEmailMessage(inv, cu, status, fromAddress, null);
    }
    private static EmailMessage createSkipEmailMessage(Invoice__c inv, Customer_Unit__c cu, String status, String fromAddress, String type) {
        EmailMessage em = new EmailMessage();
        em.Subject = status + ' - ' + (inv != null ? inv.Name : 'Invoice') + ' - ' + (inv != null ? inv.Id : null);
        em.HtmlBody = '<p>' + status + '</p>';
        em.MessageDate = System.now();
        em.ToAddress = (cu != null && cu.Account__r != null) ? cu.Account__r.Email_Address__c : null;
        em.FromAddress = fromAddress;
        em.RelatedToId = (cu != null ? cu.Id : null);
        em.Customer_Unit__c = (cu != null ? cu.Id : null);
        em.Status = '5';
        return em;
    }
    
    
    private static EmailMessage createSentEmailMessage(Invoice__c inv, Customer_Unit__c cu, String subject, String body, String type, String fromAddress) {
        EmailMessage em = new EmailMessage();
        em.Subject = subject;
        em.HtmlBody = body;
        em.MessageDate = System.now();
        em.ToAddress = (cu != null && cu.Account__r != null) ? cu.Account__r.Email_Address__c : null;
        em.FromAddress = fromAddress;
        em.RelatedToId = (cu != null ? cu.Id : null);
        em.Customer_Unit__c = (cu != null ? cu.Id : null);
        em.Status = '3';
        return em;
    }
    
    
    private static Boolean hasBlockingReceiptForUpcoming(Invoice__c inv, List<Receipt__c> receipts) {
        if (receipts == null) return false;
        for (Receipt__c r : receipts) {
            Boolean oracleOk = r.Oracle_Receipt_Status__c != 'BOUNCED' && r.Oracle_Receipt_Status__c != 'CANCELLED';
            Boolean statusOk = r.Receipt_Status__c != 'Bounced' && r.Receipt_Status__c != 'Cancelled' && r.Receipt_Status__c != 'Rejected';
            
            
            Date receiptDate = r.Cheque_Date__c != null ? r.Cheque_Date__c : null;
            Boolean dateOk = receiptDate != null && inv.Invoice_Due_Date__c != null && receiptDate == inv.Invoice_Due_Date__c;
            
            if (oracleOk && statusOk && dateOk) {
                return true;
            }
        }
        return false;
    }
    
    
    private static String buildUpcomingAndOutstandingBody(
        Customer_Unit__c cu, List<Invoice__c> upcomingList, Decimal overdueBalance, Map<Id, List<Receipt__c>> unitReceiptMap
    ) {
        String upcomingBody = buildUpcomingListBody(cu, upcomingList, true, unitReceiptMap);
        if (upcomingBody.endsWith(getPaymentFooter())) {
            upcomingBody = upcomingBody.replace(getPaymentFooter(), '');
        }
        return upcomingBody +
            '<p>In addition, we would like to draw your attention to an overdue balance of <b>AED ' +
            formatAmount(overdueBalance) + '</b>, which you are requested to settle at the earliest.</p>' +
            getPaymentFooter();
    }
    
    
    public static String buildUpcomingListBody(
        Customer_Unit__c cu, List<Invoice__c> upcomingList, Boolean hasOutstanding, Map<Id, List<Receipt__c>> unitReceiptMap
    ) {
        String msg = '<p>Dear ' + cu.Account__r.Name + ',</p>' +
            '<p>Greetings from Samana,<br>We hope this message finds you well.</p>' +
            '<p>You have the following upcoming installment(s) for your unit ' +
            cu.Name + ' at ' + cu.Project__r.Name + ':</p><ol>';
        
        for (Invoice__c inv : upcomingList) {
            Decimal displayAmount = (inv.Invoice_Status__c == 'Partially Paid' || hasOutstanding)
                ? (inv.BalanceToPay__c != null && inv.BalanceToPay__c > 0 ? inv.BalanceToPay__c : inv.Due_Amount_Inclusive_VAT__c)
                : (inv.Due_Amount_Inclusive_VAT__c != null && inv.Due_Amount_Inclusive_VAT__c > 0 ? inv.Due_Amount_Inclusive_VAT__c : inv.BalanceToPay__c);
                    
                    Decimal totalReceipted = 0;
            List<Receipt__c> receipts = unitReceiptMap?.get(inv.Customer_Unit__c) ?? new List<Receipt__c>();
            for (Receipt__c r : receipts) {
                Boolean oracleOk = r.Oracle_Receipt_Status__c != 'BOUNCED' && r.Oracle_Receipt_Status__c != 'CANCELLED';
                Boolean statusOk = r.Receipt_Status__c != 'Bounced' && r.Receipt_Status__c != 'Cancelled' && r.Receipt_Status__c != 'Rejected';
                Date receiptDate = r.Cheque_Date__c != null ? r.Cheque_Date__c : null;
                Boolean chequeDateOk = receiptDate != null &&
                    inv.Billing_Date__c != null &&
                    inv.Invoice_Due_Date__c != null &&
                    receiptDate >= inv.Billing_Date__c &&
                    receiptDate <= inv.Invoice_Due_Date__c;
                
                if (oracleOk && statusOk && chequeDateOk) {
                    totalReceipted += (r.Receipt_Amount_Project_Currency__c != null ? r.Receipt_Amount_Project_Currency__c : 0);
                }
            }
            
            Decimal outstandingAmount = displayAmount - totalReceipted;
            if (outstandingAmount < 0) outstandingAmount = 0;
            
            msg += '<li>Invoice ' + inv.Name + ' of <b>AED ' + formatAmount(displayAmount) +
                '</b> due on ' + inv.Invoice_Due_Date__c.format();
            if (outstandingAmount > 0 && outstandingAmount != displayAmount) {
                msg += ' — <b>AED ' + formatAmount(outstandingAmount) + ' remains unpaid</b>';
            }
            msg += '</li>';
        }
        
        msg += '</ol>' + getPaymentFooter();
        return msg;
    }
    
    
    
    
    public static String getOutstandingOnlyTemplate(
        Invoice__c inv, Decimal overdueBalance, Map<Id, List<Receipt__c>> unitReceiptMap
    ) {
        Decimal outstandingAmount = inv.Customer_Unit__r.Balance_to_Pay_Installment__c != null ? inv.Customer_Unit__r.Balance_to_Pay_Installment__c : 0;

        
        
        return '<p>Dear ' + inv.Customer_Unit__r.Account__r.Name + ',</p>' +
            '<p>Greetings from Samana,<br>We hope this message finds you well.</p>' +
            '<p>This is a reminder that you have a pending amount of <b>AED ' + formatAmount(outstandingAmount) + 
            '</b> for your unit ' + inv.Customer_Unit__r.Name +
            ' at ' + inv.Customer_Unit__r.Project__r.Name + ' as of today <b>'  +
            '</b>.</p>' +
            '<p>We kindly request you to settle this payment at your earliest convenience to avoid any late charges.</p>' +
            getPaymentFooter();
    }
    
    
    
    
    public static String getPaymentFooter() {
        return '<p>For your convenience, payments can be made online via:<br>' +
            '<a href="https://promotions.samanadevelopers.com/aps/pay/">https://promotions.samanadevelopers.com/aps/pay/</a></p>' +
            '<p><i>Please note, online and credit card payments are subject to a 2.5% fee (including VAT), subject to change. ' +
            'In case any online transaction may be found suspicious or reported to the authorities by any third party, ' +
            'Samana reserves the right to revoke any receipts issued against such payments and reverse the amount ' +
            'from the statement of account of the Unit.</i></p>' +
            '<p>For bank transfers, kindly use your <b>registered email address</b> to send us the proof of payment or swift copy to ' +
            '<a href="mailto:collections@samanadevelopers.com"><b>collections@samanadevelopers.com</b></a> to ensure timely allocation.</p>' +
            '<p>If you have submitted post-dated cheques, please treat this as a soft reminder to ensure that sufficient funds are available.</p>' +
            '<p>Please be advised that <b>late payment penalties of AED 1,500 / AED 5,000</b> will apply for delayed payments which is in accordance to the agreement ' +
            'executed for the Unit. To avoid such charges and processing delays, we encourage you to complete your payment ahead of the due date.</p>' +
            '<p><b>If you have already made the required payment(s), kindly disregard this notice.</b></p>' +
            '<p>If you have any questions or require further assistance, feel free to contact us at:<br>' +
            'Email: <a href="mailto:collections@samanadevelopers.com" style="color:#0b5ed7;">collections@samanadevelopers.com</a><br>' +
            'Contact: <b>800726262</b> or <b>+97145639510</b></p>' +
            '<p style="font-size:13px; color:#000000;">Thank you for choosing <b>SAMANA</b>.</p>' +
            '<p style="font-size:13px; color:#ff0000;"><u><b>Important: Please ensure your unique booking number SBXXXXX is included in the payment ' +
            'remarks/comments section for all transfers. Payments with the SB number will be processed faster, while those without it may be delayed.</u></b></p>' +
            '<p style="font-size:13px; color:#000000;">Best regards,<br>' +
            '<b>SAMANA Developers</b><br>' +
            'Level 4, Building 7, Bay Square, Business Bay<br>' +
            'P O Box 44026, United Arab Emirates</p>' +
            '</div>';
    }
}