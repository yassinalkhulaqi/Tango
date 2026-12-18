import {
  Controller,
  Get,
  NotFoundException,
  Param,
  StreamableFile,
  Header,
} from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { Public } from '../../common/decorators/public.decorator';
import { LocalDiskStorage, SAFE_KEY } from './local-disk.storage';

@ApiTags('media')
@Controller('media')
export class MediaController {
  constructor(private readonly storage: LocalDiskStorage) {}

  @Public()
  @Get('avatars/:key')
  @Header('Cache-Control', 'public, max-age=86400')
  @Header('X-Content-Type-Options', 'nosniff')
  @ApiOperation({ summary: 'Serve an uploaded avatar' })
  async avatar(@Param('key') key: string): Promise<StreamableFile> {
    // A strict key pattern means no traversal segment can reach the disk.
    const file = SAFE_KEY.test(key) ? await this.storage.read(key) : null;
    if (!file) throw new NotFoundException('Avatar not found');
    return new StreamableFile(file.bytes, { type: file.contentType });
  }
}
