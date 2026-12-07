public class FGRTriggerHandler {
    public static void handleBeforerUpdate(List<Fixed_Guaranteed_Returns__c> fgrList, Map<Id, Fixed_Guaranteed_Returns__c> oldMap) {
        Date today = Date.today();
        for (Fixed_Guaranteed_Returns__c fgr : fgrList) {
            Fixed_Guaranteed_Returns__c oldRec = oldMap.get(fgr.Id);
            if (fgr.Mode_Of_Payment__c != oldRec.Mode_Of_Payment__c) {
                if (Approval.isLocked(fgr.Id) && !Test.isRunningTest()) {
                    fgr.addError('You cannot update the Mode of Payment while the record is under approval.');
                }
            }
            
            if (fgr.Agreement_Start_Date__c != null && fgr.Agreement_End_Date__c != null &&
                (oldMap.get(fgr.Id).Agreement_Start_Date__c !=  fgr.Agreement_Start_Date__c ||
                 oldMap.get(fgr.Id).Agreement_End_Date__c != fgr.Agreement_End_Date__c)) {
                     Date startDate = fgr.Agreement_Start_Date__c;
                     Date endDate = fgr.Agreement_End_Date__c;
                     
                     // Duration
                     fgr.Duration__c = getDurationString(startDate, endDate);
                     
                     // // Due Intervals Till Date (Monthly)
                     // if (today >= startDate) {
                     //     fgr.Due_Intervals_Till_Date__c = getMonthDifference(startDate, today);
                     // } else {
                     //     fgr.Due_Intervals_Till_Date__c = 0;
                     // }
                 }
            if(fgr.Mode_of_Payment__c != null && fgr.Mode_of_Payment__c != oldMap.get(fgr.Id).Mode_of_Payment__c){
                fgr.Old_Mode_of_Payment__c = oldRec.Mode_of_Payment__c;
            }
            if(fgr.Approval_Status__c != null && fgr.Approval_Status__c != oldMap.get(fgr.Id).Approval_Status__c && fgr.Approval_Status__c == 'Rejected'){
                fgr.Mode_of_Payment__c = fgr.Old_Mode_of_Payment__c;
            }
        }
        updateFGRFields(fgrList);
    }
    
    private static String getDurationString(Date startDate, Date endDate) {
        Integer startDay = startDate.day();
        Integer startMonth = startDate.month();
        Integer startYear = startDate.year();
        
        Integer endDay = endDate.day();
        Integer endMonth = endDate.month();
        Integer endYear = endDate.year();
        
        Integer years = endYear - startYear;
        Integer months = endMonth - startMonth;
        Integer days = endDay - startDay;
        
        if (days < 0) {
            months -= 1;
            Date lastMonthEnd = Date.newInstance(endYear, endMonth, 1).addDays(-1);
            days += lastMonthEnd.day(); // adjust using days in previous month
        }
        
        if (months < 0) {
            years -= 1;
            months += 12;
        }
        
        return years + ' Years ' + months + ' Months ' + days + ' Days';
    }
    
    public static Integer getMonthDifference(Date startDate, Date endDate) {
        Integer yearDiff = endDate.year() - startDate.year();
        Integer monthDiff = endDate.month() - startDate.month();
        Integer months = yearDiff * 12 + monthDiff;
        
        if (endDate.day() < startDate.day()) {
            months -= 1;
        }
        
        return Math.max(0, months);
    }
    public static void checkValidations(List<Fixed_Guaranteed_Returns__c> fgrList, Map<Id, Fixed_Guaranteed_Returns__c> oldMap) {
        for (Fixed_Guaranteed_Returns__c rec : fgrList) {
            
            if (rec.Agreement_End_Date__c != null && rec.Agreement_End_Date__c < Date.today() && rec.Is_Migrated__c == false) {
                rec.addError('Agreement End Date cannot be in the past.');
                return;
            }
            
            if (rec.Agreement_Start_Date__c != null && rec.Agreement_End_Date__c != null &&
                rec.Agreement_End_Date__c <= rec.Agreement_Start_Date__c) {
                    rec.addError('Agreement End Date cannot be earlier than Start Date.');
                    return;
                }
            if (rec.Annual_FGR_Percentage__c != null && (rec.Annual_FGR_Percentage__c < 0 || rec.Annual_FGR_Percentage__c > 100)) {
                rec.addError('Annual FGR % cannot be negative and should be less than or equal to 100%');
                return;
            }
            
            if (rec.Admin_Fee__c != null && rec.Admin_Fee__c < 0) {
                rec.addError('Admin Fee cannot be negative.');
                return;
            }
            
            //if (rec.Agent_Discount__c != null && rec.Agent_Discount__c < 0) {
                //rec.addError('Agent Discount cannot be negative.');
                //return;
            //}
            
            if (rec.Oqood_Fee__c != null && rec.Oqood_Fee__c < 0) {
                rec.addError('Oqood Fee cannot be negative.');
                return;
            }
            
            if (rec.Amount_Received__c != null && rec.Amount_Received__c < 0) {
                rec.addError('Amount Received cannot be negative.');
                return;
            }
            if (rec.Duration__c != null && rec.Duration__c.startsWith('-')) {
                rec.addError('Duration cannot be negative.');
                return;
            }
        }
    }
    public static void updateFGRFields(List<Fixed_Guaranteed_Returns__c> fgrList){
        Set<Id> projectIds = new Set<Id>();
        Map<Id,Other_Charges__c> oqoodOtherChargesMap = new Map<Id,Other_Charges__c>();
        Map<Id,Other_Charges__c> adminOtherChargesMap = new Map<Id,Other_Charges__c>();
        
        for (Fixed_Guaranteed_Returns__c fgr : fgrList) {
            if (fgr.Customer_Unit__c != null) {
                projectIds.add(fgr.Project__c);
            }
        }
        List<Other_Charges__c> otherChargesList = [SELECT Id, Name, Price_Number__c, Net_Price__c, Calculation_Type__c, Charges_Name__c, 
                                                    Project__c, Rate__c FROM Other_Charges__c WHERE Project__c IN :projectIds AND 
                                                    Charges_Name__c IN ('Oqood Transaction Fee', 'Administration Fees') AND Calculation_Type__c = 'Amount'];

        for(Other_Charges__c oc : otherChargesList){
            if(oc.Calculation_Type__c == 'Amount' && oc.Charges_Name__c == 'Oqood Transaction Fee'){
                oqoodOtherChargesMap.put(oc.Project__c, oc);
            }
            else if(oc.Calculation_Type__c == 'Amount' && oc.Charges_Name__c == 'Administration Fees'){
                adminOtherChargesMap.put(oc.Project__c, oc);
            }
        }
        
        
        for (Fixed_Guaranteed_Returns__c fgr : fgrList) {
            if (adminOtherChargesMap.containsKey(fgr.Project__c)) {
                fgr.Admin_Fee__c = adminOtherChargesMap.get(fgr.Project__c).Net_Price__c;
            }
            if(oqoodOtherChargesMap.containsKey(fgr.Project__c)){
                fgr.Oqood_Fee__c = oqoodOtherChargesMap.get(fgr.Project__c).Net_Price__c;
            }
        }
    }
    
}