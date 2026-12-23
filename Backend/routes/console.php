<?php

use Illuminate\Support\Facades\Schedule;

Schedule::command('school:send-due')->everyMinute()->withoutOverlapping(10);
