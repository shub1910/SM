public class createFGRPaymentSchedulesController {
    @AuraEnabled
    public static String createPaymentSchedules(String recordId) {
        String response;
        List<FGR_Payment_Schedule__c> schedulesToUpsert = new List<FGR_Payment_Schedule__c>();
        List<FGR_Payment_Schedule__c> schedulesToBin = new List<FGR_Payment_Schedule__c>();

        try {
            if (String.isBlank(recordId)) {
                throw new AuraHandledException('System unable to capture record ID, please refresh the page and try again.');
            }

            Fixed_Guaranteed_Returns__c fgrRecord = [
                SELECT Id, Agreement_Start_Date__c, Agreement_End_Date__c, No_of_Installments__c,
                       FGR_Amount_Per_Installment__c, Payment_Interval__c, Installment_Start_Date__c
                FROM Fixed_Guaranteed_Returns__c
                WHERE Id = :recordId
                LIMIT 1
            ];

            // Collect missing required fields
            List<String> missingFields = new List<String>();
            if (fgrRecord.Agreement_Start_Date__c == null) missingFields.add('Agreement Start Date');
            if (fgrRecord.Agreement_End_Date__c == null) missingFields.add('Agreement End Date');
            if (fgrRecord.No_of_Installments__c == null) missingFields.add('No. of Installments');
            if (fgrRecord.FGR_Amount_Per_Installment__c == null) missingFields.add('FGR Amount Per Installment');
            if (String.isBlank(fgrRecord.Payment_Interval__c)) missingFields.add('Payment Interval');

            if (!missingFields.isEmpty()) {
                String msg = 'Missing Required Field(s): ' + String.join(missingFields, ', ');
                throw new AuraHandledException(msg);
            }

            List<FGR_Payment_Schedule__c> existingSchedules = [
                SELECT Id, Installment_No__c, Status__c
                FROM FGR_Payment_Schedule__c
                WHERE Fixed_Guaranteed_Returns__c = :recordId
                ORDER BY Installment_No__c ASC, CreatedDate ASC
            ];

            Integer totalInstallments = Integer.valueOf(fgrRecord.No_of_Installments__c);
            Integer existingCount = existingSchedules.size();

            Date startDate = fgrRecord.Installment_Start_Date__c != null 
                ? fgrRecord.Installment_Start_Date__c 
                : fgrRecord.Agreement_Start_Date__c;
            Date dueDate;

            List<Date> startDates = new List<Date>();
            List<Date> dueDates = new List<Date>();

            for (Integer i = 0; i < totalInstallments; i++) {
                startDates.add(startDate);

                if (fgrRecord.Payment_Interval__c == 'Monthly') {
                    dueDate = startDate.addMonths(1);
                } else if (fgrRecord.Payment_Interval__c == 'Quarterly') {
                    dueDate = startDate.addMonths(3);
                } else if (fgrRecord.Payment_Interval__c == 'Bi-Annual') {
                    dueDate = startDate.addMonths(6);
                } else if (fgrRecord.Payment_Interval__c == 'Yearly') {
                    dueDate = startDate.addYears(1);
                } else {
                    throw new AuraHandledException('Unsupported Payment Interval: ' + fgrRecord.Payment_Interval__c);
                }

                startDate = dueDate;
                dueDate = dueDate.addDays(-1);
                dueDates.add(dueDate);
            }
            // for (Integer i = 0; i < totalInstallments; i++) {
            //     startDates.add(startDate);

            //     // Calculate the due date to be the 1st day of the next month
            //     Date nextMonthFirstDay;

            //     if (fgrRecord.Payment_Interval__c == 'Monthly') {
            //         // Move to the next month and set the date to the 1st
            //         nextMonthFirstDay = startDate.addMonths(1);
            //         nextMonthFirstDay = Date.newInstance(nextMonthFirstDay.year(), nextMonthFirstDay.month(), 1); // 1st day of next month
            //     } else if (fgrRecord.Payment_Interval__c == 'Quarterly') {
            //         // Move 3 months ahead and set the date to the 1st
            //         nextMonthFirstDay = startDate.addMonths(3);
            //         nextMonthFirstDay = Date.newInstance(nextMonthFirstDay.year(), nextMonthFirstDay.month(), 1); // 1st day of the 3rd month
            //     } else if (fgrRecord.Payment_Interval__c == 'Bi-Annual') {
            //         // Move 6 months ahead and set the date to the 1st
            //         nextMonthFirstDay = startDate.addMonths(6);
            //         nextMonthFirstDay = Date.newInstance(nextMonthFirstDay.year(), nextMonthFirstDay.month(), 1); // 1st day of the 6th month
            //     } else if (fgrRecord.Payment_Interval__c == 'Yearly') {
            //         // Move 1 year ahead and set the date to the 1st
            //         nextMonthFirstDay = startDate.addYears(1);
            //         nextMonthFirstDay = Date.newInstance(nextMonthFirstDay.year(), nextMonthFirstDay.month(), 1); // 1st day of the next year
            //     } else {
            //         throw new AuraHandledException('Unsupported Payment Interval: ' + fgrRecord.Payment_Interval__c);
            //     }
            //     startDate = nextMonthFirstDay;
            //     dueDates.add(nextMonthFirstDay);  // Add the new due date (1st day of the next month)
            // }

            for (Integer i = 0; i < totalInstallments; i++) {
                if (i < existingCount) {
                    FGR_Payment_Schedule__c existing = existingSchedules[i];
                    existing.Installment_No__c = i + 1;
                    existing.Start_Date__c = null;
                    existing.Due_Date__c = startDates[i];
                    existing.FGR_Amount__c = fgrRecord.FGR_Amount_Per_Installment__c;
                    existing.Status__c = 'Open';
                    schedulesToUpsert.add(existing);
                } else {
                    FGR_Payment_Schedule__c newSchedule = new FGR_Payment_Schedule__c();
                    newSchedule.Fixed_Guaranteed_Returns__c = fgrRecord.Id;
                    newSchedule.Installment_No__c = i + 1;
                    newSchedule.Start_Date__c = null;
                    newSchedule.Due_Date__c = startDates[i];
                    newSchedule.FGR_Amount__c = fgrRecord.FGR_Amount_Per_Installment__c;
                    newSchedule.Status__c = 'Open';
                    schedulesToUpsert.add(newSchedule);
                }
            }

            if (existingCount > totalInstallments) {
                for (Integer i = totalInstallments; i < existingCount; i++) {
                    FGR_Payment_Schedule__c toBin = existingSchedules[i];
                    schedulesToBin.add(toBin);
                }
            }

            if (!schedulesToUpsert.isEmpty()) upsert schedulesToUpsert;
            if (!schedulesToBin.isEmpty()) delete schedulesToBin;

            response = 'Success';
        } catch (Exception e) {
            response = e.getMessage(); // Return exact message to LWC
        }

        return response;
    }
}