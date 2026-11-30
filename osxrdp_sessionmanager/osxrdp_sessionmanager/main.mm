//
//  main.m
//  osxrdp_sessionmanager
//
//  Created by byungho on 1/24/26.
//

#include "pch.h"
#include "utils.h"
#include "duprun.h"
#include <sys/stat.h>
#include <fcntl.h>
#include <pwd.h>
#include <unistd.h>

#import "sessionmanager/sessionmanagerserver.h"

#define _LOG_CONFIG_PATH "/etc/osxrdp/log_sessionmanager.conf"

int main(int argc, const char * argv[]) {
    
    // OS 업데이트 시 /Library/Logs 하위의 모든 파일이 사라짐.... 뭐지
    mkdir("/Library/Logs/osxrdp", 0755);

    // xrdp 는 _osxrdp 계정으로 실행되어 로그 폴더에 파일을 만들 수 없으므로 파일을 미리 생성 (지워지더라도...)
    int xrdpLogFd = open("/Library/Logs/osxrdp/xrdp.log", O_WRONLY | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0644);
    if (xrdpLogFd >= 0) {
        struct passwd* svc = getpwnam("_osxrdp");
        // 소유자 설정
        if (svc != NULL) {
            fchown(xrdpLogFd, svc->pw_uid, svc->pw_gid);
        }
        
        close(xrdpLogFd);
    }

    // initialize log
    int re = dzlog_init(_LOG_CONFIG_PATH, "osxrdp_sessionmanager");
    if (re != 0) {
        NSLog(@"[osxrdp_sessionmanager] could not initialize log. %s", _LOG_CONFIG_PATH);
        
        return 1;
    }
    
    // check is root process
    if (is_root_process() == 0) {
        NSLog(@"[osxrdp_sessionmanager] osxrdp sessionmanager must run as root.");
        dzlog_error("[osxrdp_sessionmanager] osxrdp sessionmanager must run as root.");
        
        return 1;
    }
    
    // 중복 실행 확인
    duprun* dup = duprun_initialize("com.byungho.osxrdp.sessionmanager");
    if (dup == NULL) {
        NSLog(@"[osxrdp_sessionmanager] program already running.");
        dzlog_error("[osxrdp_sessionmanager] program already running.");
        
        return 1;
    }
    
    dzlog_info("[osxrdp_sessionmanager] --- osxrdp sessionmanager started! ---");
    dzlog_info("[osxrdp_sessionmanager] created by byungho kim - https://github.com/bho3538/osxrdp");
    
    SessionManagerServer server;
    
    server.Start();
    
    pause();
    
    server.Stop();
    
    duprun_release(dup);
    dup = NULL;
    
    dzlog_info("[osxrdp_sessionmanager] --- osxrdp sessionmanager ended ---");
    
    return EXIT_SUCCESS;
}
