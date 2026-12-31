import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/platform_contact_provider.dart';
import 'glass_card.dart';

class PlatformContactCard extends ConsumerWidget {
  const PlatformContactCard({super.key});

  Future<void> _open(BuildContext context, Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        context.locale.languageCode == 'ar' ? 'تعذّر فتح الرابط.' : 'Could not open the link.',
      )));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ar = context.locale.languageCode == 'ar';
    final brand = ref.watch(platformContactProvider);
    return brand.when(
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) => const SizedBox.shrink(),
      data: (p) {
        final address = ar ? p.addressAr : p.addressEn;
        return GlassCard(padding: EdgeInsets.zero, child: Column(
          children: [
            ListTile(title: Text(ar ? p.nameAr : p.nameEn),
              subtitle: Text(ar ? 'التواصل مع المنصة' : 'Platform contact'),
              leading: const Icon(Icons.info_outline_rounded)),
            if (p.website != null) ListTile(
              leading: const Icon(Icons.language), title: Text(ar ? 'الموقع الرسمي' : 'Official website'),
              onTap: () => _open(context, p.website!)),
            if (p.email != null) ListTile(
              leading: const Icon(Icons.mail_outline), title: Text(p.email!),
              onTap: () => _open(context, Uri(scheme: 'mailto', path: p.email!))),
            if (p.phone != null) ListTile(leading: const Icon(Icons.phone_outlined), title: Text(p.phone!, textDirection: TextDirection.ltr)),
            if (address != null) ListTile(leading: const Icon(Icons.location_on_outlined), title: Text(address)),
            if(p.links.isNotEmpty)Padding(
              padding:const EdgeInsets.all(12),
              child:Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:8,children:[
                for(final link in p.links) Material(
                  color:Colors.transparent,
                  borderRadius:BorderRadius.circular(12),
                  clipBehavior:Clip.antiAlias,
                  child:_SocialLinkButton(url:link.url, label:ar?link.labelAr:link.labelEn,onPressed:()=>_open(context,link.url))),
              ]),
            ),
          ],
        ));
      },
    );
  }
}

class _SocialLinkButton extends StatelessWidget {
  final Uri url;
  final String label;
  final VoidCallback onPressed;
  const _SocialLinkButton({required this.url, required this.label, required this.onPressed});
  @override
  Widget build(BuildContext context) {
    final dark=Theme.of(context).brightness==Brightness.dark;
    final gray=dark?const Color(0xFF9CA3AF):const Color(0xFF6B7280);
    return IconButton(
      tooltip:label,
      style:IconButton.styleFrom(
        minimumSize:const Size(48,48),
        foregroundColor:gray,
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),
        side:BorderSide(color:dark?const Color(0xFF6B7280):const Color(0xFF9CA3AF)),
      ),
      onPressed:onPressed,
      icon:_SocialIcon(url:url,color:gray),
    );
  }
}

class _SocialIcon extends StatelessWidget {
  final Uri url;
  final Color color;
  const _SocialIcon({required this.url,required this.color});
  @override
  Widget build(BuildContext context) {
    final host=url.host.toLowerCase();
    bool matches(String domain)=>host==domain||host.endsWith('.$domain');
    String? artwork;
    if(matches('youtube.com')||matches('youtu.be')){
      artwork='<path d="M23.5 6.2A3 3 0 0 0 21.4 4C19.5 3.5 12 3.5 12 3.5S4.5 3.5 2.6 4A3 3 0 0 0 .5 6.2C0 8.1 0 12 0 12s0 3.9.5 5.8A3 3 0 0 0 2.6 20c1.9.5 9.4.5 9.4.5s7.5 0 9.4-.5a3 3 0 0 0 2.1-2.2c.5-1.9.5-5.8.5-5.8s0-3.9-.5-5.8ZM9.5 15.6V8.4l6.3 3.6z" fill-rule="evenodd"/>';
    }else if(matches('facebook.com')||matches('fb.com')){
      artwork='<path d="M14 24V14h3.4l.5-4H14V7.5c0-1.2.4-2 2-2h2V2a23 23 0 0 0-3-.2C11.6 1.8 9.5 4 9.5 7.5V10H6v4h3.5v10z"/>';
    }else if(matches('instagram.com')){
      artwork='<rect x="2" y="2" width="20" height="20" rx="6" fill="none" stroke="black" stroke-width="2"/><circle cx="12" cy="12" r="4" fill="none" stroke="black" stroke-width="2"/><circle cx="18" cy="6" r="1.2"/>';
    }else if(matches('tiktok.com')){
      artwork='<path d="M14 2h3c.3 2 1.7 3.7 4 4v3c-1.5 0-2.9-.5-4-1.4V16a6 6 0 1 1-6-6h1v3h-1a3 3 0 1 0 3 3V2Z"/>';
    }else if(matches('x.com')||matches('twitter.com')){
      artwork='<path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25h6.914l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z"/>';
    }else if(matches('linkedin.com')){
      artwork='<path d="M2 8h4v14H2zM4 1a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5zM9 8h4v2c1-2 3-2.5 5-2.5 4 0 4 3 4 6v8.5h-4v-8c0-2-1-3-2.5-3S13 12 13 14v8H9z"/>';
    }else if(matches('pinterest.com')){
      artwork='<path d="M12 0C5.373 0 0 5.373 0 12c0 5.084 3.163 9.426 7.627 11.174-.105-.949-.2-2.405.042-3.441.218-.937 1.407-5.965 1.407-5.965s-.359-.719-.359-1.782c0-1.668.967-2.914 2.171-2.914 1.023 0 1.518.769 1.518 1.69 0 1.029-.655 2.568-.994 3.995-.283 1.194.599 2.169 1.777 2.169 2.133 0 3.772-2.249 3.772-5.495 0-2.873-2.064-4.882-5.012-4.882-3.414 0-5.418 2.561-5.418 5.207 0 1.031.397 2.138.893 2.738a.36.36 0 0 1 .083.345c-.091.379-.293 1.194-.333 1.361-.052.217-.174.264-.402.159-1.493-.698-2.428-2.889-2.428-4.649 0-3.785 2.75-7.262 7.929-7.262 4.163 0 7.398 2.967 7.398 6.931 0 4.136-2.608 7.464-6.227 7.464-1.216 0-2.359-.631-2.75-1.378l-.748 2.853c-.271 1.043-1.002 2.35-1.492 3.146C9.57 23.812 10.763 24 12 24c6.627 0 12-5.373 12-12 0-6.627-5.373-12-12-12z"/>';
    }else if(matches('reddit.com')){
      artwork='<path d="M12 0A12 12 0 0 0 0 12a12 12 0 0 0 12 12 12 12 0 0 0 12-12A12 12 0 0 0 12 0zm5.01 4.744c.688 0 1.25.561 1.25 1.249a1.25 1.25 0 0 1-2.498.056l-2.597-.547-.8 3.747c1.824.07 3.48.632 4.674 1.488.308-.309.73-.491 1.207-.491.968 0 1.754.786 1.754 1.754 0 .716-.435 1.333-1.01 1.614a3.111 3.111 0 0 1 .042.52c0 2.694-3.13 4.87-7.004 4.87-3.874 0-7.004-2.176-7.004-4.87 0-.183.015-.366.043-.534A1.748 1.748 0 0 1 4.028 12c0-.968.786-1.754 1.754-1.754.463 0 .898.196 1.207.49 1.207-.883 2.878-1.43 4.744-1.487l.885-4.182a.319.319 0 0 1 .153-.192.319.319 0 0 1 .246-.042l2.906.617a1.214 1.214 0 0 1 1.101-.706zM9.25 12C8.561 12 8 12.56 8 13.25s.561 1.249 1.25 1.249S10.5 13.94 10.5 13.25 9.94 12 9.25 12zm5.5 0c-.69 0-1.25.56-1.25 1.25s.56 1.249 1.25 1.249S16 13.94 16 13.25 15.44 12 14.75 12zm-5.15 3.5a.75.75 0 0 0-1.06 1.06c.57.57 1.44.94 2.46.94s1.89-.37 2.46-.94a.75.75 0 1 0-1.06-1.06c-.32.32-.82.5-1.4.5s-1.08-.18-1.4-.5z"/>';
    }else if(matches('quora.com')){
      artwork='<path d="M12.05 0C5.424 0 .05 5.373.05 12s5.374 12 12 12c1.57 0 3.07-.3 4.447-.846l1.923 2.31c.38.457.938.703 1.505.703.427 0 .857-.14 1.218-.428 1.163-.927 1.279-2.545.353-3.708l-1.378-1.71C21.81 18.17 23.95 15.3 23.95 12c0-6.627-5.373-12-12-12zm.002 4.5a7.5 7.5 0 1 1 0 15 7.5 7.5 0 0 1 0-15zm-.002 3a4.5 4.5 0 1 0 0 9 4.5 4.5 0 0 0 0-9zm.002 2.25a2.25 2.25 0 1 1 0 4.5 2.25 2.25 0 0 1 0-4.5zm3.4 5.6c.3.3.6.7.9 1.1l2.1 2.5c.2.2.3.5.3.8 0 .8-.6 1.4-1.4 1.4-.4 0-.8-.2-1.1-.5l-2.1-2.5c-.2-.2-.3-.5-.3-.8 0-.8.6-1.4 1.4-1.4.1 0 .2 0 .2.02z"/>';
    }else if(matches('medium.com')){
      artwork='<path d="M2.846 6.887c.03-.295-.083-.586-.303-.784l-2.24-2.7V3h6.958l5.378 11.795L17.361 3h6.639v.403l-1.916 1.837a.57.57 0 0 0-.217.55v13.42a.57.57 0 0 0 .217.55l1.871 1.837V22h-9.432v-.403l1.936-1.882c.19-.19.19-.246.19-.55V8.228l-5.39 13.727h-.73L4.8 8.228v9.201c-.052.384.076.772.344 1.052l2.517 3.058V22H0v-.403l2.517-3.058c.266-.28.388-.67.329-1.052V6.887z"/>';
    }else if(matches('snapchat.com')){
      artwork='<path d="M12.153 2c-3.45 0-6.03 1.917-6.03 5.435 0 1.35.33 2.61.864 3.69-.9-.03-2.07.15-2.64 1.08-.39.63-.21 1.5.54 1.8.51.21 1.2.3 2.04.3.3 1.44 1.05 2.52 2.04 3.15.48.3 1.02.51 1.53.51.51 0 1.02-.21 1.53-.51.99-.63 1.74-1.71 2.04-3.15.84 0 1.53-.09 2.04-.3.75-.3.93-1.17.54-1.8-.57-.93-1.74-1.11-2.64-1.08.54-1.08.87-2.34.87-3.69 0-3.518-2.58-5.435-6.03-5.435zm0 1.2c2.7 0 4.83 1.44 4.83 4.235 0 1.26-.3 2.34-.78 3.24-.12.21-.06.48.12.63.84.54 1.8.75 2.76.75.24 0 .45.03.6.09.09.03.12.15.06.24-.3.48-1.08.69-1.98.69-.24 0-.45.15-.51.39-.3 1.44-.99 2.46-1.89 3.03-.36.24-.75.36-1.14.36-.39 0-.78-.12-1.14-.36-.9-.57-1.59-1.59-1.89-3.03-.06-.24-.27-.39-.51-.39-.9 0-1.68-.21-1.98-.69-.06-.09-.03-.21.06-.24.15-.06.36-.09.6-.09.96 0 1.92-.21 2.76-.75.18-.15.24-.42.12-.63-.48-.9-.78-1.98-.78-3.24 0-2.795 2.13-4.235 4.83-4.235z"/>';
    }else if(matches('threads.net')||matches('threads.com')){
      artwork='<path d="M12.186 24h-.007c-3.58 0-6.278-1.13-8.03-3.357C2.494 18.53 2 15.68 2 12.584 2 9.488 2.494 6.637 4.149 4.52C5.901 2.294 8.599 1.164 12.179 1.164c3.58 0 6.278 1.13 8.03 3.357C21.864 6.637 22.358 9.488 22.358 12.584c0 3.096-.494 5.947-2.149 8.063C18.457 22.873 15.759 24 12.179 24h.007zm0-2.4c2.6 0 4.6-.8 5.9-2.4 1.3-1.6 1.9-3.8 1.9-6.6 0-2.8-.6-5-1.9-6.6-1.3-1.6-3.3-2.4-5.9-2.4s-4.6.8-5.9 2.4C4.9 7.6 4.4 9.8 4.4 12.6c0 2.8.6 5 1.9 6.6 1.3 1.6 3.3 2.4 5.9 2.4z"/>';
    }else if(matches('whatsapp.com')){
      artwork='<path d="M12 2a10 10 0 0 0-8.5 15.2L2 22l4.9-1.4A10 10 0 1 0 12 2zm5.5 14c-.2.6-1.2 1.2-1.7 1.3-.5.1-1 .1-1.6-.1-3.5-1.1-5.8-4.3-6-4.5-.1-.2-1.3-1.7-1.3-3.3 0-1.6.8-2.4 1.1-2.7.3-.3.6-.4.8-.4h.6c.2 0 .4 0 .6.4.2.5.7 1.8.8 1.9.1.1.1.3 0 .5-.1.2-.2.3-.3.5-.1.1-.3.3-.1.6.2.3.8 1.3 1.8 2.1 1.2 1 2.3 1.3 2.6 1.5.3.1.5.1.7-.1.2-.2.7-.8.9-1.1.2-.3.4-.2.6-.1.3.1 1.6.8 1.9.9.3.1.5.2.6.3.1.1.1.6-.1 1.2z"/>';
    }
    if(artwork==null)return Icon(Icons.open_in_new,color:color);
    return SvgPicture.string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">$artwork</svg>',width:24,height:24,colorFilter:ColorFilter.mode(color,BlendMode.srcIn));
  }
}
