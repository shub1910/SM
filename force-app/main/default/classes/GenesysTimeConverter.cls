public class GenesysTimeConverter {

    public static String convertToGST(String input) {
        if (String.isBlank(input)) return null;

        // Example input:
        // Tue Mar 31 2026 15:52:39 GMT+0530 (India Standard Time)

        List<String> parts = input.split(' ');

        String month = parts[1];
        String day = parts[2];
        String year = parts[3];
        String timeObj= parts[4];
        String gmtOffset = parts[5]; // GMT+0530

        Map<String, String> monthMap = new Map<String, String>{
            'Jan'=>'01','Feb'=>'02','Mar'=>'03','Apr'=>'04',
            'May'=>'05','Jun'=>'06','Jul'=>'07','Aug'=>'08',
            'Sep'=>'09','Oct'=>'10','Nov'=>'11','Dec'=>'12'
        };

        // Build ISO-like string
        String formatted = year + '-' + monthMap.get(month) + '-' + day + ' ' + timeObj;

        // Parse into Datetime (treated as local, so we adjust manually)
        Datetime dt = Datetime.valueOf(formatted);

        // ---- Handle source timezone offset ----
        Integer sign = gmtOffset.contains('+') ? 1 : -1;
        Integer hrs = Integer.valueOf(gmtOffset.substring(4, 6));
        Integer mins = Integer.valueOf(gmtOffset.substring(6, 8));

        Integer totalMinutes = sign * (hrs * 60 + mins);

        // Convert to UTC
        dt = dt.addMinutes(-totalMinutes);

        // Convert UTC → GST (+4 hours)
        dt = dt.addHours(4);

        // Return as formatted string (you can change format)
        return dt.format('yyyy-MM-dd HH:mm:ss');
    }
}