public with sharing class FGRStatementController {

    public SOAController soa { get; private set; }
    public Boolean hasSOA    { get; private set; }
    
    public String headerName1    { get; private set; }
    public String headerName2    { get; private set; }
    public String signatureEmail { get; private set; }

    public StatementWrapper stmt { get; private set; }

    public FGRStatementController(ApexPages.StandardController sc) {

        Fixed_Guaranteed_Returns__c fgr = [
            SELECT Id,
                   Name,
                   Customer_Unit__c,
                   Agreement_Start_Date__c,
                   Agreement_End_Date__c,
                   Duration__c,
                   Total_FGR_Amount__c,
                   No_Of_Years__c,
                   No_of_Installments__c,
                   Payment_Interval__c,
                   Annual_FGR_Amount__c,
                   FGR_Invoiced_Amount__c,
                   FGR_Paid_Amount__c,
                   FGR_Pending_Amount__c
            FROM Fixed_Guaranteed_Returns__c
            WHERE Id = :sc.getId()
            LIMIT 1
        ];
        
        ApexPages.currentPage().getHeaders().put(
            'content-disposition',
            'inline; filename="' + buildFileName(fgr.Name) + '"'
        );

        // ---------- First section: same calculations as the SOA ----------
        hasSOA = false;
        if (fgr.Customer_Unit__c != null) {
            soa = new SOAController(
                new ApexPages.StandardController(new Customer_Unit__c(Id = fgr.Customer_Unit__c))
            );
            hasSOA = (soa.customerUnit != null);
        }

        // ---------- Header: same source as the SOA page ----------
        signatureEmail = System.Label.SamanaSignatureEmail;

        if (hasSOA && String.isNotBlank(soa.BussinessName_Part1)) {
            headerName1 = soa.BussinessName_Part1;
            headerName2 = soa.BussinessName_Part2;
        } 

        // ---------- FGR summary ----------
        stmt = new StatementWrapper();

        stmt.agreementStartDate = fmtDate(fgr.Agreement_Start_Date__c);
        stmt.agreementEndDate   = fmtDate(fgr.Agreement_End_Date__c);
        stmt.duration           = str(fgr.Duration__c);
        stmt.fgrInvoiced        = fmtNum(fgr.FGR_Invoiced_Amount__c);
        stmt.fgrPaid            = fmtNum(fgr.FGR_Paid_Amount__c);
        stmt.annualRent       = fmtNum(fgr.Annual_FGR_Amount__c);
        stmt.noOfYears        = fmtNum(fgr.No_Of_Years__c);
        stmt.totalRent        = fmtNum(fgr.Total_FGR_Amount__c);
        stmt.noOfInstallments = fmtInt(fgr.No_of_Installments__c);
        stmt.interval         = str(fgr.Payment_Interval__c);

        // ---------- Payment schedule with totals ----------
        stmt.schedule = new List<ScheduleRow>();
        Integer i = 1;
        Decimal totalDue = 0;
        Decimal sumFgr = 0, sumInvoiced = 0, sumPaid = 0, sumBalance = 0;
        Date today = Date.today();

        for (FGR_Payment_Schedule__c ps : [SELECT Id, FGR_Amount__c, Due_Date__c, Paid__c, Invoiced__c
                                           FROM FGR_Payment_Schedule__c
                                           WHERE Fixed_Guaranteed_Returns__c = :fgr.Id
                                           ORDER BY Due_Date__c ASC])
        {
            if (ps.Due_Date__c != null && ps.Due_Date__c <= today) {
                totalDue += nz(ps.FGR_Amount__c);
            }

            Decimal fgrAmount      = nz(ps.FGR_Amount__c);
            Decimal invoicedAmount = ps.Invoiced__c ? fgrAmount : 0;
            Decimal paidAmount     = ps.Paid__c ? fgrAmount : 0;
            Decimal balanceAmount  = invoicedAmount - paidAmount;

            sumFgr      += fgrAmount;
            sumInvoiced += invoicedAmount;
            sumPaid     += paidAmount;
            sumBalance  += balanceAmount;

            ScheduleRow r = new ScheduleRow();
            r.srNo           = i++;
            r.fgrAmount      = fmtNum(fgrAmount);
            r.dueDate        = fmtDate(ps.Due_Date__c);
            r.invoicedAmount = fmtNum(invoicedAmount);
            r.paidAmount     = fmtNum(paidAmount);
            r.balanceAmount  = fmtNum(balanceAmount);
            stmt.schedule.add(r);
        }

        stmt.totalFgrDue    = fmtNum(totalDue);
        stmt.totalPending   = fmtNum(totalDue - nz(fgr.FGR_Paid_Amount__c));  
        stmt.totalFgrAmount = fmtNum(sumFgr);
        stmt.totalInvoiced  = fmtNum(sumInvoiced);
        stmt.totalPaid      = fmtNum(sumPaid);
        stmt.totalBalance   = fmtNum(sumBalance);
    }

    private static final String FGR_PAGE_NAME = 'FgrStatementPdf';

    @AuraEnabled(cacheable=true)
    public static String generateFGR(Id fgrId) {
        PageReference pageRef = new PageReference('/apex/' + FGR_PAGE_NAME + '?id=' + fgrId);
        Blob blobData = Test.isRunningTest() ? Blob.valueOf('Test class') : pageRef.getContent();
        return EncodingUtil.base64Encode(blobData);
    }
    
    public static String buildFileName(String recordName) {
        String safe = String.isBlank(recordName)
            ? ''
            : recordName.replaceAll('[\\\\/:*?"<>|]', '-').trim();
        return 'FGR Statement(' + safe + ').pdf';
    }

    private static Decimal nz(Decimal d) {
        return d == null ? 0 : d;
    }

    private static String str(Object o) {
        return o == null ? '' : String.valueOf(o);
    }

    public static String fmtInt(Decimal d) {
        return d == null ? '' : String.valueOf(d.intValue());
    }

    public static String fmtDate(Date d) {
        return d == null ? '' : Datetime.newInstance(d, Time.newInstance(0, 0, 0, 0)).format('dd/MM/yyyy');
    }

    public static String fmtNum(Decimal d) {
        if (d == null) return '';
        String s = d.setScale(2, RoundingMode.HALF_UP).toPlainString();
        Boolean neg = s.startsWith('-');
        if (neg) s = s.substring(1);
        List<String> parts = s.split('\\.');
        String intPart = parts[0], out = '';
        while (intPart.length() > 3) {
            out = ',' + intPart.substring(intPart.length() - 3) + out;
            intPart = intPart.substring(0, intPart.length() - 3);
        }
        return (neg ? '-' : '') + intPart + out + '.' + parts[1];
    }

    // ---------- Wrapper classes ----------
    public class StatementWrapper {
        public String agreementStartDate { get; set; }
        public String agreementEndDate   { get; set; }
        public String duration           { get; set; }
        public String fgrInvoiced        { get; set; }
        public String fgrPaid            { get; set; }
        public String totalFgrDue        { get; set; }
        public String totalPending       { get; set; }

        public String annualRent       { get; set; }
        public String noOfYears        { get; set; }
        public String totalRent        { get; set; }
        public String noOfInstallments { get; set; }
        public String interval         { get; set; }

        // Schedule totals
        public String totalFgrAmount { get; set; }
        public String totalInvoiced  { get; set; }
        public String totalPaid      { get; set; }
        public String totalBalance   { get; set; }

        public List<ScheduleRow> schedule { get; set; }
    }

    public class ScheduleRow {
        public Integer srNo          { get; set; }
        public String fgrAmount      { get; set; }
        public String dueDate        { get; set; }
        public String invoicedAmount { get; set; }
        public String paidAmount     { get; set; }
        public String balanceAmount  { get; set; }
    }
}