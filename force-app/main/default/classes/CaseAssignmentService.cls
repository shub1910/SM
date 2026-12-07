/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : CaseAssignmentService
 * Author          : pruthvi
 * Created Date    : Jan 25, 2026
 * Last Modified By: pruthvi
 * Last Modified On: Jan 25, 2026
 * Description     : This class handles the assignment methods. as of now it is basic but in future this can be used to different departments based on their requirement
 * Bitrix-23950
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Jan 25, 2026  │ pruthvi      │ pruthvi--Email-to-case--Bitrix-23950
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

public class CaseAssignmentService {

    public static Id assignRoundRobin(Id queueId) {
        return RoundRobinStateService.getNextUser(queueId, false);
    }

    public static Id assignLoadBalancing(Id queueId) {
        return RoundRobinStateService.getNextUser(queueId, true);
    }
}