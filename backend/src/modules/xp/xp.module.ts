import { Module } from '@nestjs/common';
import { LeaderboardModule } from '../leaderboard/leaderboard.module';
import { XpController } from './xp.controller';
import { XpService } from './xp.service';

@Module({
  imports: [LeaderboardModule],
  controllers: [XpController],
  providers: [XpService],
  exports: [XpService],
})
export class XpModule {}
