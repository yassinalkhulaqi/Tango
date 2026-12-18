import { Module } from '@nestjs/common';
import { LocalDiskStorage } from './local-disk.storage';
import { MediaController } from './media.controller';
import { FILE_STORAGE } from './storage';

@Module({
  controllers: [MediaController],
  providers: [
    LocalDiskStorage,
    { provide: FILE_STORAGE, useExisting: LocalDiskStorage },
  ],
  exports: [FILE_STORAGE, LocalDiskStorage],
})
export class MediaModule {}
